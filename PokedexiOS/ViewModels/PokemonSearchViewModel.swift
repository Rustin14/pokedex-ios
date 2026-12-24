//
//  PokemonSearchViewModel.swift
//  PokedexiOS
//

import Combine
import Foundation

@MainActor
final class PokemonSearchViewModel: ObservableObject {
    enum State: Equatable {
        /// There is no search yet, so the types are offered to browse the Pokédex.
        case types([PokemonGroup])
        case collection(PokemonCollectionState)
    }

    // MARK: Published Properties
    @Published private(set) var state: State = .collection(.loading)
    @Published var showReadError: Bool = false
    @Published var searchText: String = .empty {
        didSet {
            pokedex.searchText = searchText
        }
    }

    // MARK: Dependencies
    private let pokedex: PokedexListViewModel
    private var cancellables: Set<AnyCancellable> = []

    // MARK: Initializer
    init(pokedex: PokedexListViewModel) {
        self.pokedex = pokedex
        pokedex.$state
            .sink { [weak self] in self?.update(with: $0) }
            .store(in: &cancellables)

        // Without content, the failure is already part of the state.
        pokedex.$showError
            .filter { $0 }
            .sink { [weak self] _ in self?.showReadError = true }
            .store(in: &cancellables)
    }

    // MARK: Functions
    func load() {
        pokedex.fetchAllPokemons()
    }

    func retry() {
        pokedex.retry()
    }

    /// Relies on the search already applied, not on the text, which changes before the results do.
    private func update(with collection: PokemonCollectionState) {
        if case .content(let pokemon) = collection, !pokedex.isSearching {
            state = .types(PokemonGroup.types(of: pokemon))
        } else {
            state = .collection(collection)
        }
    }
}
