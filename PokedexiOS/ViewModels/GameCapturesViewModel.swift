//
//  GameCapturesViewModel.swift
//  PokedexiOS
//

import Combine
import CoreData
import os

/// The record of the Pokémon caught in a game.
@MainActor
final class GameCapturesViewModel: ObservableObject {
    // MARK: Published Properties
    /// National numbers of the caught Pokémon. `nil` if they couldn't be read.
    @Published private(set) var caught: Set<Int16>?
    @Published var showSaveError: Bool = false

    // MARK: Dependencies
    let game: PokemonGame
    private let store: CaughtPokemonStoring
    private let logger = Logger(subsystem: "PokedexiOS", category: "Captures")

    // MARK: Initializer
    init(game: PokemonGame, store: CaughtPokemonStoring = CoreDataStack.shared.context) {
        self.game = game
        self.store = store
        load()
    }

    // MARK: Functions
    func load() {
        do {
            caught = try store.caughtPokemon(in: game)
        } catch {
            logger.error("Reading the caught Pokémon failed: \(error.localizedDescription)")
        }
    }

    /// Marks a Pokémon as caught, or removes the mark.
    func toggleCaught(_ pokemonID: Int16) {
        guard let caught else {
            return
        }

        do {
            try store.setCaught(!caught.contains(pokemonID), pokemonID: pokemonID, in: game)
            self.caught = caught.symmetricDifference([pokemonID])
        } catch {
            logger.error("Saving a caught Pokémon failed: \(error.localizedDescription)")
            showSaveError = true
        }
    }
}
