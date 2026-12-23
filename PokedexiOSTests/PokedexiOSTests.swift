//
//  PokedexiOSTests.swift
//  PokedexiOSTests
//
//  Created by Gabriel Flores on 28/03/25.
//

import Testing
import CoreData
import Foundation
@testable import PokedexiOS

@Suite(.serialized)
@MainActor
struct PokedexiOSTests {
    @Test func importerPersistsAllBaseStatistics() throws {
        let context = try makeInMemoryContext()
        let pokemonModel = try makePokemonModel()

        try PokemonDataImporter(context: context).importPokemonData([pokemonModel])

        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        let pokemon = try #require(context.fetch(request).first)
        let stats = try #require(pokemon.baseStats)

        #expect(stats.hp == 45)
        #expect(stats.attack == 49)
        #expect(stats.defense == 49)
        #expect(stats.spAttack == 65)
        #expect(stats.spDefense == 65)
        #expect(stats.speed == 45)
    }

    @Test func importerIsIdempotent() throws {
        let context = try makeInMemoryContext()
        let pokemonModel = try makePokemonModel()
        let importer = PokemonDataImporter(context: context)

        try importer.importPokemonData([pokemonModel])
        try importer.importPokemonData([pokemonModel])

        let pokemonRequest: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        let statsRequest: NSFetchRequest<BaseStats> = BaseStats.fetchRequest()

        #expect(try context.count(for: pokemonRequest) == 1)
        #expect(try context.count(for: statsRequest) == 1)
    }

    @Test func importerBackfillsStatisticsForExistingPokemon() throws {
        let context = try makeInMemoryContext()
        let existingPokemon = Pokemon(context: context)
        existingPokemon.id = 1
        try context.save()

        try PokemonDataImporter(context: context).importPokemonData([makePokemonModel()])

        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", 1)
        let pokemon = try #require(context.fetch(request).first)
        let stats = try #require(pokemon.baseStats)

        #expect(stats.hp == 45)
        #expect(stats.spAttack == 65)
        #expect(try context.count(for: request) == 1)
    }

    private func makeInMemoryContext() throws -> NSManagedObjectContext {
        let container = NSPersistentContainer(
            name: "PokemonDataModel",
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]

        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }

        if let loadError {
            throw loadError
        }

        return container.viewContext
    }

    private func makePokemonModel() throws -> PokemonModel {
        let json = """
        {
          "id": 1,
          "name": {
            "english": "Bulbasaur",
            "japanese": "フシギダネ",
            "chinese": "妙蛙种子",
            "french": "Bulbizarre"
          },
          "type": ["Grass", "Poison"],
          "base": {
            "HP": 45,
            "Attack": 49,
            "Defense": 49,
            "Sp. Attack": 65,
            "Sp. Defense": 65,
            "Speed": 45
          },
          "species": "Seed Pokémon",
          "description": "A seed grows on its back.",
          "region": "Kanto",
          "evolution": { "next": [["2", "Level 16"]] },
          "profile": {
            "height": "0.7 m",
            "weight": "6.9 kg",
            "egg": ["Monster", "Grass"],
            "ability": [["Overgrow", "false"]],
            "gender": "87.5:12.5"
          },
          "image": {
            "sprite": "sprite.png",
            "thumbnail": "thumbnail.png",
            "hires": "hires.png"
          }
        }
        """

        return try JSONDecoder().decode(PokemonModel.self, from: Data(json.utf8))
    }
}
