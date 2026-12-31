//
//  PokemonDataImporterTests.swift
//  PokedexiOSTests
//

import CoreData
import Foundation
import Testing
@testable import PokedexiOS

/// Uses a store on disk, because saving conflicts depend on it.
@Suite(.serialized)
@MainActor
final class PokemonDataImporterTests {
    private let folder: URL
    private let stack: CoreDataStack

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let container = NSPersistentContainer(
            name: "PokemonDataModel",
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
        container.persistentStoreDescriptions = [
            NSPersistentStoreDescription(url: folder.appending(path: "Test.sqlite"))
        ]
        stack = CoreDataStack(container: container)
    }

    deinit {
        let coordinator = stack.persistentContainer.persistentStoreCoordinator
        for store in coordinator.persistentStores {
            try? coordinator.remove(store)
        }
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Renewing data

    @Test func importRenewsExistingPokemonAndKeepsFavorites() async throws {
        try await importPokemon([pokemon()])
        try #require(try fetchPokemon().first).isFavorite = true
        try stack.context.save()

        try await importPokemon([
            pokemon(name: "Renamed", types: ["Fire"], attack: 99, next: [["3", "Level 32"]]),
            pokemon(id: 2)
        ])

        stack.context.refreshAllObjects()
        let all = try fetchPokemon()
        #expect(all.map(\.id) == [1, 2])
        #expect(all.map(\.isFavorite) == [true, false])

        let renewed = try #require(all.first)
        #expect(renewed.name?.english == "Renamed")
        #expect(renewed.baseStats?.attack == 99)
        #expect(renewed.types == [.fire])
        #expect((renewed.evolution?.nextEvolution as? Set<NextEvolution>)?.map(\.pokemonId) == [3])
    }

    @Test func importStoresSpanishTextsWhenAvailable() async throws {
        var translated = pokemon(name: "Great Tusk")
        translated["name"] = [
            "english": "Great Tusk", "japanese": "", "chinese": "", "french": "", "spanish": "Colmilargo"
        ]
        translated["speciesSpanish"] = "Pokémon Paradoja"
        translated["descriptionSpanish"] = "Una descripción."

        try await importPokemon([translated, pokemon(id: 2)])

        let all = try fetchPokemon()
        #expect(all.map { $0.name?.spanish } == ["Colmilargo", nil])
        #expect(all.map(\.speciesSpanish) == ["Pokémon Paradoja", nil])
        #expect(all.map(\.pokemonDescriptionSpanish) == ["Una descripción.", nil])
        #expect(all.first?.name?.english == "Great Tusk")
        #expect(all.first?.species == "Seed Pokémon")
    }

    @Test func importStoresFormsAndPokedexNumbersWithoutAddingPokemon() async throws {
        try await importPokemon([pokemon()])

        let saved = try fetchPokemon()
        #expect(saved.map(\.id) == [1])
        #expect(saved.first?.types == [.grass, .poison])
        let form = try #require((saved.first?.forms as? Set<PokemonForm>)?.first)
        #expect(form.id == 10_001)
        #expect(form.region == "Hisui")
        #expect(form.types == [.fire, .rock])
        #expect(form.baseStats?.attack == 75)
        #expect((form.ability as? Set<Ability>)?.map(\.abilityName) == ["Rock Head"])
        #expect(form.height == "0.8 m")
        #expect(form.weight == "22.7 kg")
        #expect(form.images?.hiresURL == "form-hires.png")
        #expect(form.localizedName(in: .english) == "Hisuian Form")
        #expect(form.localizedName(in: .spanish) == "Forma de Hisui")
        let entries = try #require(saved.first?.pokedexEntries as? Set<PokedexEntry>)
        #expect(Dictionary(uniqueKeysWithValues: entries.map { ($0.pokedex, $0.number) }) == ["kanto": 1, "hisui": 7])
    }

    @Test func importKeepsTheOrderOfTheTypes() async throws {
        try await importPokemon([
            pokemon(id: 6, types: ["Fire", "Flying"]),
            pokemon(id: 130, types: ["Water", "Flying"]),
            pokemon(id: 227, types: ["Steel", "Flying"]),
            pokemon(id: 641, types: ["Flying"])
        ])

        stack.context.reset()
        #expect(try fetchPokemon().map { $0.types.map(\.rawValue) } == [
            ["Fire", "Flying"], ["Water", "Flying"], ["Steel", "Flying"], ["Flying"]
        ])
    }

    @Test func repeatedImportLeavesNoDuplicatesOrOrphans() async throws {
        try await importPokemon([pokemon()])
        try stack.context.setCaught(true, pokemonID: 1, in: .emerald)
        var team = Team(name: "Rain", regulation: "M-D")
        team.members = [TeamMember(pokemonID: "bulbasaur")]
        try stack.context.save(team, order: nil)
        let expected = try countObjects()
        #expect(expected["PokemonType"] == 4)
        #expect(expected["PokemonForm"] == 1)
        #expect(expected["PokedexEntry"] == 2)
        #expect(expected.values.allSatisfy { $0 > 0 })

        try await importPokemon([pokemon()])

        #expect(try countObjects() == expected)
    }

    @Test func favoriteMarkedDuringTheImportIsKept() async throws {
        try await importPokemon([pokemon()])
        let context = stack.backgroundContext()
        let viewContext = stack.context
        nonisolated(unsafe) let favorite = try #require(try fetchPokemon().first)
        let models = try JSONDecoder().decode(
            [PokemonModel].self,
            from: JSONSerialization.data(withJSONObject: [pokemon(name: "Renamed")])
        )

        // The import has already read the Pokémon when the user marks it.
        var userSave: Result<Void, Error>?
        let observer = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextWillSave,
            object: context,
            queue: nil
        ) { _ in
            userSave = Result {
                favorite.isFavorite = true
                try viewContext.save()
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        try context.performAndWait {
            _ = try PokemonDataImporter(context: context).importPokemonData(models)
        }

        try #require(userSave).get()
        stack.context.refreshAllObjects()
        let saved = try #require(try fetchPokemon().first)
        #expect(saved.isFavorite)
        #expect(saved.name?.english == "Renamed")
    }

    @Test func favoriteMarkedOnOutdatedDataKeepsTheImport() throws {
        let pokemon = Pokemon(context: stack.context)
        pokemon.id = 1
        pokemon.region = "Old"
        try stack.context.save()
        stack.context.automaticallyMergesChangesFromParent = false

        let context = stack.backgroundContext()
        try context.performAndWait {
            try #require(try context.fetch(Pokemon.fetchRequest()).first).region = "New"
            try context.save()
        }
        pokemon.isFavorite = true
        try stack.context.save()

        stack.context.refreshAllObjects()
        #expect(pokemon.isFavorite)
        #expect(pokemon.region == "New")
    }

    @Test func bundledPokedexCanBeImportedTwice() async throws {
        let count = try await runImport(from: "pokedex.json", in: .main).get()
        let expected = try countObjects()
        #expect(expected["Pokemon"] == count)

        _ = try await runImport(from: "pokedex.json", in: .main).get()

        #expect(try countObjects() == expected)
    }

    // MARK: Failures

    @Test func failedImportSavesNothing() async throws {
        try await importPokemon([pokemon()])

        await #expect(throws: PokemonImportError.self) {
            try await importPokemon([
                pokemon(name: "Renamed"),
                pokemon(id: 2, next: [["3"]])
            ])
        }
        stack.context.refreshAllObjects()
        #expect(try fetchPokemon().map { $0.name?.english } == ["Bulbasaur"])
    }

    @Test func missingOrDamagedFileFailsWithoutCrashing() async throws {
        let missing = await runImport(from: "missing.json", in: try #require(Bundle(url: folder)))
        #expect(throws: CocoaError.self) { try missing.get() }

        let damaged = await runImport(from: "pokedex.json", in: try makeBundle(with: Data("[{".utf8)))
        #expect(throws: DecodingError.self) { try damaged.get() }
    }

    @Test func storeThatCannotBeOpenedIsKeptAndCanBeRetried() async throws {
        try await importPokemon([pokemon()])
        let coordinator = stack.persistentContainer.persistentStoreCoordinator
        for store in coordinator.persistentStores {
            try coordinator.remove(store)
        }
        let storeURL = folder.appending(path: "Test.sqlite")
        let backupURL = folder.appending(path: "Backup.sqlite")
        try FileManager.default.moveItem(at: storeURL, to: backupURL)
        let damaged = Data("This is not a database".utf8)
        try damaged.write(to: storeURL)

        let container = NSPersistentContainer(
            name: "PokemonDataModel",
            managedObjectModel: stack.persistentContainer.managedObjectModel
        )
        container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: storeURL)]
        let reopened = CoreDataStack(container: container)
        #expect(!reopened.isStoreLoaded)
        #expect(try Data(contentsOf: storeURL) == damaged)

        try FileManager.default.removeItem(at: storeURL)
        try FileManager.default.moveItem(at: backupURL, to: storeURL)
        reopened.loadStore()
        #expect(reopened.isStoreLoaded)
        #expect(try reopened.context.count(for: Pokemon.fetchRequest()) == 1)

        for store in container.persistentStoreCoordinator.persistentStores {
            try container.persistentStoreCoordinator.remove(store)
        }
    }

    // MARK: Helpers

    private func importPokemon(_ pokemon: [[String: Any]]) async throws {
        let data = try JSONSerialization.data(withJSONObject: pokemon)
        _ = try await runImport(from: "pokedex.json", in: try makeBundle(with: data)).get()
    }

    /// `Bundle` caches its contents, so each file needs its own folder.
    private func makeBundle(with data: Data) throws -> Bundle {
        let bundleFolder = folder.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: bundleFolder, withIntermediateDirectories: true)
        try data.write(to: bundleFolder.appending(path: "pokedex.json"))
        return try #require(Bundle(url: bundleFolder))
    }

    private func runImport(from fileName: String, in bundle: Bundle) async -> Result<Int, Error> {
        await withCheckedContinuation { continuation in
            PokemonDataImporter.importData(from: fileName, in: bundle, stack: stack) { result in
                continuation.resume(returning: result)
            }
        }
    }

    private func fetchPokemon() throws -> [Pokemon] {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        return try stack.context.fetch(request)
    }

    private func countObjects() throws -> [String: Int] {
        let entities = stack.persistentContainer.managedObjectModel.entitiesByName.keys
        return try entities.reduce(into: [:]) { counts, entity in
            counts[entity] = try stack.context.count(for: NSFetchRequest<NSManagedObject>(entityName: entity))
        }
    }

    private func pokemon(
        id: Int = 1,
        name: String = "Bulbasaur",
        types: [String] = ["Grass", "Poison"],
        attack: Int = 49,
        next: [[String]] = [["2", "Level 16"]]
    ) -> [String: Any] {
        [
            "id": id,
            "name": ["english": name, "japanese": "", "chinese": "", "french": ""],
            "type": types,
            "base": [
                "HP": 45, "Attack": attack, "Defense": 49, "Sp. Attack": 65, "Sp. Defense": 65, "Speed": 45
            ],
            "species": "Seed Pokémon",
            "description": "A seed grows on its back.",
            "region": "Kanto",
            "evolution": ["next": next, "prev": ["172", "high Friendship"]],
            "profile": [
                "height": "0.7 m",
                "weight": "6.9 kg",
                "egg": ["Monster", "Grass"],
                "ability": [["Overgrow", "false"], ["Chlorophyll", "true"]],
                "gender": "87.5:12.5"
            ],
            "image": ["sprite": "sprite.png", "thumbnail": "thumbnail.png", "hires": "hires.png"],
            "forms": [[
                "id": 10_000 + id,
                "region": "Hisui",
                "name": ["english": "Hisuian Form", "spanish": "Forma de Hisui"],
                "type": ["Fire", "Rock"],
                "base": [
                    "HP": 60, "Attack": 75, "Defense": 45, "Sp. Attack": 65, "Sp. Defense": 50, "Speed": 55
                ],
                "height": "0.8 m",
                "weight": "22.7 kg",
                "ability": [["Rock Head", "true"]],
                "image": ["sprite": "form.png", "thumbnail": "form.png", "hires": "form-hires.png"]
            ]],
            "pokedexNumbers": ["kanto": id, "hisui": id + 6]
        ]
    }
}
