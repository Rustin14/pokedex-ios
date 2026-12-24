//
//  PokemonDashboardViewModel.swift
//  PokedexiOS
//

import Combine
import CoreData
import Foundation
import os
import UIKit

@MainActor
final class PokemonDashboardViewModel: ObservableObject {
    enum State: Equatable {
        case loading
        case failed
        case empty
        case content(PokemonDashboard)
    }

    // MARK: Published Properties
    @Published private(set) var state: State = .loading
    @Published var showError: Bool = false
    @Published var showReadError: Bool = false

    // MARK: Dependencies
    private let pokedex: PokedexListViewModel
    private let now: () -> Date
    private let logger = Logger(subsystem: "PokedexiOS", category: "Dashboard")
    private var cancellables: Set<AnyCancellable> = []

    // MARK: Initializer
    init(
        pokedex: PokedexListViewModel,
        now: @escaping () -> Date = Date.init,
        notificationCenter: NotificationCenter = .default
    ) {
        self.pokedex = pokedex
        self.now = now
        pokedex.$state
            .sink { [weak self] in self?.update(with: $0) }
            .store(in: &cancellables)

        // Without content, the failure is already part of the state.
        pokedex.$showError
            .filter { $0 }
            .sink { [weak self] _ in self?.showReadError = true }
            .store(in: &cancellables)

        // Sent at midnight, or on return to the app if it was suspended, to change the featured Pokémon.
        notificationCenter.publisher(for: UIApplication.significantTimeChangeNotification)
            .sink { [weak self] _ in
                guard let self else {
                    return
                }
                self.update(with: self.pokedex.state)
            }
            .store(in: &cancellables)
    }

    // MARK: Functions
    func load() {
        pokedex.fetchAllPokemons()
    }

    func retry() {
        pokedex.retry()
    }

    func importAgain() {
        pokedex.importAgain()
    }

    func toggleFavorite(_ pokemon: Pokemon) {
        do {
            try pokemon.toggleFavorite()
        } catch {
            logger.error("Saving a favorite failed: \(error.localizedDescription)")
            showError = true
        }
        load()
    }

    private func update(with collection: PokemonCollectionState) {
        switch collection {
        case .loading:
            state = .loading
        case .failed:
            state = .failed
        case .empty, .noResults:
            state = .empty
        case .content(let pokemon):
            state = PokemonDashboard(pokemon: pokemon, date: now()).map(State.content) ?? .empty
        }
    }
}
