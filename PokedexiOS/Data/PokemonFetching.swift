//
//  PokemonFetching.swift
//  PokedexiOS
//

import CoreData

/// Reads Pokémon from the local store.
protocol PokemonFetching {
    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon]
    func refreshAllObjects()
}

extension NSManagedObjectContext: PokemonFetching {
    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon] {
        try fetch(request)
    }
}
