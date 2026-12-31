//
//  CaughtPokemonStoring.swift
//  PokedexiOS
//

import CoreData

/// The user's record of the Pokémon caught in each game. An import never changes it.
protocol CaughtPokemonStoring {
    /// National numbers of the Pokémon caught in a game.
    func caughtPokemon(in game: PokemonGame) throws -> Set<Int16>
    /// Saves the change right away. If it can't be saved, the record stays as it was.
    func setCaught(_ isCaught: Bool, pokemonID: Int16, in game: PokemonGame) throws
}

extension NSManagedObjectContext: CaughtPokemonStoring {
    func caughtPokemon(in game: PokemonGame) throws -> Set<Int16> {
        let request: NSFetchRequest<CaughtPokemon> = CaughtPokemon.fetchRequest()
        request.predicate = NSPredicate(format: "game == %@", game.rawValue)
        return Set(try fetch(request).map(\.pokemonID))
    }

    func setCaught(_ isCaught: Bool, pokemonID: Int16, in game: PokemonGame) throws {
        let request: NSFetchRequest<CaughtPokemon> = CaughtPokemon.fetchRequest()
        request.predicate = NSPredicate(format: "game == %@ AND pokemonID == %d", game.rawValue, pokemonID)
        let saved = try fetch(request)

        if !isCaught {
            saved.forEach(delete)
        } else if saved.isEmpty {
            let caught = CaughtPokemon(context: self)
            caught.game = game.rawValue
            caught.pokemonID = pokemonID
        }

        try saveOrRollback()
    }

    /// If the changes can't be saved, everything stays as it was.
    func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
