//
//  Pokemon+Favorite.swift
//  PokedexiOS
//

import CoreData

extension Pokemon {
    /// Saves the change right away. If it can't be saved, the Pokémon stays as it was.
    func toggleFavorite() throws {
        isFavorite.toggle()

        do {
            try managedObjectContext?.save()
        } catch {
            isFavorite.toggle()
            throw error
        }
    }
}
