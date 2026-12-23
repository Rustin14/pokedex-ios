//
//  PokemonFavoritesViewModel.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 13/11/25.
//

import Foundation
import CoreData
import Combine
import os

@MainActor
class PokemonFavoritesViewModel: ObservableObject {
    // MARK: Published Properties
    @Published private(set) var state: PokemonCollectionState = .loading
    @Published var searchText: String = .empty
    @Published var errorMessage: String?
    @Published var showError: Bool = false

    // MARK: Properties
    private var source: PokemonCollectionSource = .loading
    private var searchQuery: String = .empty
    private let logger = Logger(subsystem: "PokedexiOS", category: "Favorites")

    // MARK: Dependencies
    private let store: PokemonFetching
    private var cancellables: Set<AnyCancellable> = Set<AnyCancellable>()

    // MARK: Initializer
    init(
        store: PokemonFetching = CoreDataStack.shared.context,
        searchDebounce: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(300)
    ) {
        self.store = store
        observeSearch(debounce: searchDebounce)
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

    func fetchFavoritePokemon() {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: .fetchByFavorites)
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]

        do {
            source = .loaded(try store.fetchPokemon(request))
        } catch {
            logger.error("Reading favorites failed: \(error.localizedDescription)")

            // Without content, the failure state replaces the alert.
            if case .loaded(let pokemon) = source, !pokemon.isEmpty {
                errorMessage = error.localizedDescription
                showError = true
            } else {
                source = .failed
            }
        }
        updateState()
    }

    private func updateState() {
        state = PokemonCollectionState(source: source, query: searchQuery)
    }
}
