//
//  PokemonDataModelMigrationTests.swift
//  PokedexiOSTests
//

import CoreData
import Foundation
import Testing
@testable import PokedexiOS

@Suite(.serialized)
@MainActor
struct PokemonDataModelMigrationTests {
    @Test(arguments: ["PokemonDataModel", "PokemonDataModel 2", "PokemonDataModel 3", "PokemonDataModel 4", "PokemonDataModel 5", "PokemonDataModel 6"])
    func storeFromAnOlderModelKeepsFavoritesAndData(modelName: String) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let storeURL = folder.appending(path: "Test.sqlite")
        try createStore(at: storeURL, modelName: modelName)

        let currentModel = CoreDataStack.shared.persistentContainer.managedObjectModel
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(
            type: .sqlite,
            at: storeURL
        )
        #expect(!currentModel.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata))

        // Opens the store the same way as the app.
        let container = NSPersistentContainer(name: "PokemonDataModel", managedObjectModel: currentModel)
        container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: storeURL)]
        let stack = CoreDataStack(container: container)
        defer { closeStores(of: container.persistentStoreCoordinator) }

        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        let all = try stack.context.fetch(request)

        #expect(all.map(\.id) == [1, 2])
        #expect(all.map(\.isFavorite) == [true, false])
        let favorite = try #require(all.first)
        #expect(favorite.pokemonDescription == "A seed grows on its back.")
        #expect(favorite.name?.english == "Bulbasaur")
        #expect(Set(favorite.types) == [.grass, .poison])
        if !["PokemonDataModel", "PokemonDataModel 2"].contains(modelName) {
            // Older models didn't keep the order.
            #expect(favorite.types == [.grass, .poison])
        }
        #expect(favorite.name?.spanish == nil)
        #expect(favorite.speciesSpanish == nil)
        #expect(favorite.pokemonDescriptionSpanish == nil)

        #expect(favorite.baseStats?.attack == 49)
        #expect(favorite.images?.spriteURL == "sprite.png")
        #expect((favorite.ability as? Set<Ability>)?.map(\.abilityName) == ["Overgrow"])
        #expect((favorite.eggGroup as? Set<EggGroup>)?.map(\.groupName) == ["Monster"])
        #expect((favorite.evolution?.nextEvolution as? Set<NextEvolution>)?.map(\.pokemonId) == [2])
        #expect((favorite.evolution?.previousEvolution as? Set<PreviousEvolution>)?.map(\.pokemonId) == [172])

        #expect(try stack.context.caughtPokemon(in: .platinum) == (modelName == "PokemonDataModel 6" ? [2] : []))
        #expect(try stack.context.caughtPokemon(in: .emerald).isEmpty)
        try stack.context.setCaught(true, pokemonID: 1, in: .emerald)

        #expect(try stack.context.teams().isEmpty)
        try stack.context.save(Team(name: "Rain", regulation: "M-D"), order: nil)

        // The import completes the inverse relationships that the older models left empty.
        let models: [PokemonModel] = try load("pokedex.json", in: .main)
        try PokemonDataImporter(context: stack.context).importPokemonData(models)
        stack.context.reset()

        let renewed = try stack.context.fetch(request)
        #expect(renewed.count == models.count)
        #expect(renewed.filter(\.isFavorite).map(\.id) == [1])
        #expect(try stack.context.caughtPokemon(in: .emerald) == [1])
        #expect(try stack.context.teams().map(\.name) == ["Rain"])
        for entity in ["Name", "EggGroup", "Evolution", "PokemonForm", "PokedexEntry"] {
            let children = try stack.context.fetch(NSFetchRequest<NSManagedObject>(entityName: entity))
            #expect(!children.isEmpty)
            #expect(children.allSatisfy { $0.value(forKey: "pokemon") != nil }, "\(entity)")
        }
        // These belong to a Pokémon or to one of its forms.
        for entity in ["PokemonType", "BaseStats", "Images", "Ability"] {
            let children = try stack.context.fetch(NSFetchRequest<NSManagedObject>(entityName: entity))
            #expect(!children.isEmpty)
            #expect(children.allSatisfy { child in
                (child.value(forKey: "pokemon") != nil) != (child.value(forKey: "form") != nil)
            }, "\(entity)")
        }
        #expect(try stack.context.count(for: Name.fetchRequest()) == models.count)
    }

    @Test func everyRelationshipHasAnInverse() {
        let model = CoreDataStack.shared.persistentContainer.managedObjectModel
        for entity in model.entities {
            for (name, relationship) in entity.relationshipsByName {
                #expect(relationship.inverseRelationship != nil, "\(entity.name ?? "").\(name)")
            }
        }
    }

    // MARK: Helpers

    /// Fills the same relationships as the importer did, which left some of the inverse ones empty.
    private func createStore(at url: URL, modelName: String) throws {
        let modelURL = try #require(
            Bundle.main.url(
                forResource: modelName,
                withExtension: "mom",
                subdirectory: "PokemonDataModel.momd"
            )
        )
        let model = try #require(NSManagedObjectModel(contentsOf: modelURL))
        // The generated classes belong to the current model.
        for entity in model.entities {
            entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)
        }

        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        _ = try coordinator.addPersistentStore(type: .sqlite, at: url)
        defer { closeStores(of: coordinator) }

        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator

        func insert(_ entity: String, _ values: [String: Any]) -> NSManagedObject {
            let object = NSEntityDescription.insertNewObject(forEntityName: entity, into: context)
            object.setValuesForKeys(values)
            return object
        }

        let types = [insert("PokemonType", ["typeName": "Grass"]), insert("PokemonType", ["typeName": "Poison"])]
        let hasOrderedTypes = model.entitiesByName["Pokemon"]?.relationshipsByName["type"]?.isOrdered == true
        let stats = insert("BaseStats", ["attack": 49])
        let ability = insert("Ability", ["abilityName": "Overgrow"])
        let eggGroup = insert("EggGroup", ["groupName": "Monster"])
        let evolution = insert("Evolution", [
            "nextEvolution": NSSet(object: insert("NextEvolution", ["pokemonId": 2])),
            "previousEvolution": NSSet(object: insert("PreviousEvolution", ["pokemonId": 172]))
        ])
        let favorite = insert("Pokemon", [
            "id": 1,
            "isFavorite": true,
            "pokemonDescription": "A seed grows on its back.",
            "name": insert("Name", ["english": "Bulbasaur"]),
            "type": hasOrderedTypes ? NSOrderedSet(array: types) : NSSet(array: types),
            "images": insert("Images", ["spriteURL": "sprite.png"]),
            "baseStats": stats,
            "ability": NSSet(object: ability),
            "eggGroup": NSSet(object: eggGroup),
            "evolution": evolution
        ])
        for child in [stats, ability, eggGroup, evolution] {
            child.setValue(favorite, forKey: "pokemon")
        }
        let other = NSEntityDescription.insertNewObject(forEntityName: "Pokemon", into: context)
        other.setValuesForKeys(["id": 2, "isFavorite": false])
        if model.entitiesByName["CaughtPokemon"] != nil {
            _ = insert("CaughtPokemon", ["game": PokemonGame.platinum.rawValue, "pokemonID": 2])
        }

        try context.save()
    }

    private func closeStores(of coordinator: NSPersistentStoreCoordinator) {
        for store in coordinator.persistentStores {
            try? coordinator.remove(store)
        }
    }
}
