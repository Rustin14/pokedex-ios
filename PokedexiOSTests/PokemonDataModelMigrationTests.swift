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
    @Test func storeFromTheFirstModelKeepsFavoritesAndData() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let storeURL = folder.appending(path: "Test.sqlite")
        try createStoreWithFirstModel(at: storeURL)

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
        #expect((favorite.type as? Set<PokemonType>)?.map(\.typeName) == ["Grass"])
        #expect(favorite.name?.spanish == nil)
        #expect(favorite.speciesSpanish == nil)
        #expect(favorite.pokemonDescriptionSpanish == nil)
    }

    // MARK: Helpers

    private func createStoreWithFirstModel(at url: URL) throws {
        let modelURL = try #require(
            Bundle.main.url(
                forResource: "PokemonDataModel",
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

        let name = NSEntityDescription.insertNewObject(forEntityName: "Name", into: context)
        name.setValue("Bulbasaur", forKey: "english")
        let type = NSEntityDescription.insertNewObject(forEntityName: "PokemonType", into: context)
        type.setValue("Grass", forKey: "typeName")

        let favorite = NSEntityDescription.insertNewObject(forEntityName: "Pokemon", into: context)
        favorite.setValuesForKeys([
            "id": 1,
            "isFavorite": true,
            "pokemonDescription": "A seed grows on its back.",
            "name": name,
            "type": NSSet(object: type)
        ])
        let other = NSEntityDescription.insertNewObject(forEntityName: "Pokemon", into: context)
        other.setValuesForKeys(["id": 2, "isFavorite": false])

        try context.save()
    }

    private func closeStores(of coordinator: NSPersistentStoreCoordinator) {
        for store in coordinator.persistentStores {
            try? coordinator.remove(store)
        }
    }
}
