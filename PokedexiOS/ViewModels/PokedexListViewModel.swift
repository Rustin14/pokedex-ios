//
//  PokedexListViewModel.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 22/09/25.
//

import Foundation
import SwiftUI
import Combine
import CoreData
import os

@MainActor
class PokedexListViewModel: ObservableObject {
    // MARK: Published Properties
    @Published private(set) var state: PokemonCollectionState = .loading
    @Published var searchText: String = .empty
    @Published var errorMessage: String?
    @Published var showError: Bool = false

    // MARK: Properties
    private var pokemon: [Pokemon]?
    private var readFailed: Bool = false
    private var searchQuery: String = .empty
    private var importStatus: PokemonImportStatus
    private let imageCache: NSCache = NSCache<AnyObject, AnyObject>()
    var mapImage: UIImage? = nil
    private let logger = Logger(subsystem: "PokedexiOS", category: "Pokedex")

    /// Whether `state` already reflects a search. The text changes a moment earlier.
    var isSearching: Bool {
        !searchQuery.isEmpty
    }

    // MARK: Dependencies
    private let store: PokemonFetching
    private let importer: PokemonImporting
    private var cancellables: Set<AnyCancellable> = Set<AnyCancellable>()

    // MARK: Initializer
    init(
        importer: PokemonImporting,
        store: PokemonFetching = CoreDataStack.shared.context,
        searchDebounce: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(300)
    ) {
        self.importer = importer
        self.store = store
        importStatus = importer.status
        observeSearch(debounce: searchDebounce)
        observeImport()
    }

    // MARK: Functions
    private func observeSearch(debounce: DispatchQueue.SchedulerTimeType.Stride) {
        $searchText
            .searchQuery(debounce: debounce)
            .sink { [weak self] query in
                self?.searchQuery = query
                self?.updateState()
            }
            .store(in: &cancellables)
    }

    private func observeImport() {
        importer.statusPublisher
            .dropFirst()
            .sink { [weak self] status in
                self?.importStatusDidChange(to: status)
            }
            .store(in: &cancellables)
    }

    private func importStatusDidChange(to status: PokemonImportStatus) {
        importStatus = status

        if status == .completed {
            store.refreshAllObjects()
            fetchAllPokemons()
        } else {
            updateState()
        }
    }

    // Obtener todos los Pokémon
    func fetchAllPokemons() {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        request.relationshipKeyPathsForPrefetching = ["name", "type", "images"]
        loadPokemon(with: request)
    }

    // Buscar un Pokémon por ID
    func fetchPokemon(byId id: Int16) -> Pokemon? {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: .fetchByIdQuery, id)
        request.fetchLimit = .one

        do {
            return try store.fetchPokemon(request).first
        } catch {
            showError = true
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // Buscar Pokémon por tipo
    func fetchPokemons(byType type: String) {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: .fetchByTypeQuery, type)
        loadPokemon(with: request)
    }

    private func loadPokemon(with request: NSFetchRequest<Pokemon>) {
        do {
            pokemon = try store.fetchPokemon(request)
            readFailed = false
        } catch {
            logger.error("Reading the Pokédex failed: \(error.localizedDescription)")
            readFailed = true

            // Without content, the failure state replaces the alert.
            if hasPokemon {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
        updateState()
    }

    /// Repeats whatever prevented the Pokédex from loading.
    func retry() {
        if importStatus == .failed {
            importer.startImport()
        } else {
            fetchAllPokemons()
        }
    }

    func importAgain() {
        importer.startImport()
    }

    private var hasPokemon: Bool {
        pokemon?.isEmpty == false
    }

    private var source: PokemonCollectionSource {
        if let pokemon, !pokemon.isEmpty {
            return .loaded(pokemon)
        }

        switch importStatus {
        case .notStarted, .inProgress:
            return .loading
        case .failed:
            return .failed
        case .completed:
            if readFailed {
                return .failed
            }
            return pokemon.map { .loaded($0) } ?? .loading
        }
    }

    private func updateState() {
        state = PokemonCollectionState(source: source, query: searchQuery)
    }

    // Guardar cambios
    func save() {
        CoreDataStack.shared.save()
    }
}
