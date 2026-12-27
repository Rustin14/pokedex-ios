//
//  StatisticsCalculatorViewModel.swift
//  PokedexiOS
//

import Combine
import CoreData
import os

@MainActor
final class StatisticsCalculatorViewModel: ObservableObject {
    // MARK: Published Properties
    @Published var pokemon: Pokemon
    @Published var build = StatisticsBuild()
    @Published var selection = PokemonStatistic.attack
    @Published var isChoosingPokemon = false
    @Published var showReadError = false
    /// What can be chosen instead of `pokemon`.
    @Published private(set) var pokedex: [Pokemon] = []

    // MARK: Properties
    private let store: PokemonFetching?
    private let logger = Logger(subsystem: "PokedexiOS", category: "Calculator")

    /// The Pokédex is read from the context of the Pokémon unless there is another `store`.
    init(pokemon: Pokemon, store: PokemonFetching? = nil) {
        self.pokemon = pokemon
        self.store = store ?? pokemon.managedObjectContext
    }

    // MARK: Functions
    func choosePokemon() {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        request.relationshipKeyPathsForPrefetching = ["name", "type", "images"]
        do {
            pokedex = try store?.fetchPokemon(request) ?? []
            isChoosingPokemon = true
        } catch {
            logger.error("Reading the Pokédex failed: \(error.localizedDescription)")
            showReadError = true
        }
    }
}
