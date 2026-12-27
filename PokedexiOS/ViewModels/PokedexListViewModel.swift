//
//  PokedexListViewModel.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 22/09/25.
//

import Foundation
import Combine
import CoreData
import os

@MainActor
class PokedexListViewModel: ObservableObject {
    // MARK: Published Properties
    @Published private(set) var state: PokemonCollectionState = .loading
    @Published var searchText: String = .empty
    @Published var showError: Bool = false
    /// What to show instead of the content of `state` while a filter is active. Empty if nothing matches.
    @Published private(set) var filteredSections: [PokedexSection]?
    /// The same as `filteredSections`, but without the search. Empty without a game.
    @Published private(set) var gameSections: [PokedexSection] = []
    @Published var filter: PokedexFilter {
        didSet {
            // Reading again prefetches what the filter needs.
            fetchAllPokemons()
        }
    }

    // MARK: Properties
    private var pokemon: [Pokemon]?
    private var readFailed: Bool = false
    private var searchQuery: String = .empty
    private var importStatus: PokemonImportStatus
    private let logger = Logger(subsystem: "PokedexiOS", category: "Pokedex")

    // MARK: Dependencies
    private let store: PokemonFetching
    private let importer: PokemonImporting
    private var cancellables: Set<AnyCancellable> = Set<AnyCancellable>()

    // MARK: Initializer
    init(
        importer: PokemonImporting,
        store: PokemonFetching = CoreDataStack.shared.context,
        filter: PokedexFilter = PokedexFilter(),
        searchDebounce: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(300)
    ) {
        self.importer = importer
        self.store = store
        self.filter = filter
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
        if filter.game != nil {
            request.relationshipKeyPathsForPrefetching? += ["pokedexEntries", "forms.images"]
        }

        do {
            pokemon = try store.fetchPokemon(request)
            readFailed = false
        } catch {
            logger.error("Reading the Pokédex failed: \(error.localizedDescription)")
            readFailed = true

            // Without content, the failure state replaces the alert.
            if hasPokemon {
                showError = true
            }
        }
        gameSections = filter.game == nil ? [] : filter.sections(of: pokemon ?? [], query: .empty)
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

    /// Data saved by an older version has no Pokédex of any game until the import ends.
    private var lacksGameData: Bool {
        guard let game = filter.game, let pokemon, gameSections.isEmpty else {
            return false
        }
        return PokedexFilter(game: game).sections(of: pokemon, query: .empty).isEmpty
    }

    private var source: PokemonCollectionSource {
        if let pokemon, !pokemon.isEmpty, !lacksGameData {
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
        let source = source
        state = PokemonCollectionState(source: source, query: searchQuery)

        if filter.isActive, case .loaded(let pokemon) = source, !pokemon.isEmpty {
            filteredSections = filter.sections(of: pokemon, query: searchQuery)
        } else {
            filteredSections = nil
        }
    }
}
