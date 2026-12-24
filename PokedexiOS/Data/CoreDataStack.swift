//
//  CoreDataStack.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 23/08/25.
//

import Foundation
import CoreData
import os

extension Notification.Name {
    static let pokemonDataImportDidFinish = Notification.Name(
        "pokemonDataImportDidFinish"
    )
}

// MARK: - Core Data Stack

class CoreDataStack {
    static let shared = CoreDataStack()
    
    let persistentContainer: NSPersistentContainer

    init(container: NSPersistentContainer = NSPersistentContainer(name: "PokemonDataModel")) {
        persistentContainer = container
        loadStore()
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = Self.mergePolicy
    }

    var isStoreLoaded: Bool {
        !persistentContainer.persistentStoreCoordinator.persistentStores.isEmpty
    }

    /// A failure leaves the file as it was, because it holds the favorites. It can be called again.
    func loadStore() {
        guard !isStoreLoaded else {
            return
        }
        persistentContainer.loadPersistentStores { _, error in
            if let error {
                Logger(subsystem: "PokedexiOS", category: "Store").error("Store failed to open: \(error)")
            }
        }
    }

    /// When an import and the user save at the same time, each one only overrides the properties it
    /// changed. The import never changes `isFavorite` on existing Pokémon, so the user's choice is kept.
    private static var mergePolicy: NSMergePolicy {
        NSMergePolicy(merge: .mergeByPropertyObjectTrumpMergePolicyType)
    }
    
    var context: NSManagedObjectContext {
        return persistentContainer.viewContext
    }
    
    func backgroundContext() -> NSManagedObjectContext {
        let context: NSManagedObjectContext = persistentContainer.newBackgroundContext()
        context.mergePolicy = Self.mergePolicy
        return context
    }
    
    func save(_ context: NSManagedObjectContext? = nil) {
        let contextToSave: NSManagedObjectContext = context ?? self.context
        
        if contextToSave.hasChanges {
            do {
                try contextToSave.save()
            } catch {
                print("Error saving context: \(error)")
            }
        }
    }
}

// MARK: - JSON to Core Data Manager
enum PokemonImportError: Error {
    case invalidAbility(pokemonID: Int)
    case invalidEvolution(pokemonID: Int)
}

class PokemonDataImporter {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext = CoreDataStack.shared.context) {
        self.context = context
    }
    
    /// Adds the missing Pokémon and renews the data of the existing ones, except for `isFavorite`.
    /// Everything is saved at once. If it throws, the caller has to roll back the context.
    @discardableResult
    func importPokemonData(_ pokemonModels: [PokemonModel]) throws -> Int {
        var pokemonByID = try fetchPokemonByID()

        for pokemonModel in pokemonModels {
            let pokemon = pokemonByID[pokemonModel.id] ?? createPokemon()
            pokemonByID[pokemonModel.id] = pokemon
            try update(pokemon, from: pokemonModel)
        }

        if context.hasChanges {
            try context.save()
        }

        return pokemonModels.count
    }

    private func fetchPokemonByID() throws -> [Int: Pokemon] {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.relationshipKeyPathsForPrefetching = [
            "name", "baseStats", "ability", "type", "images", "eggGroup",
            "evolution.nextEvolution", "evolution.previousEvolution"
        ]
        return Dictionary(
            try context.fetch(request).map { (Int($0.id), $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private func createPokemon() -> Pokemon {
        let pokemon: Pokemon = Pokemon(context: context)
        pokemon.isFavorite = false
        return pokemon
    }
    
    private func update(_ pokemon: Pokemon, from pokemonModel: PokemonModel) throws {
        updateProfile(from: pokemonModel, for: pokemon)
        updateBaseStats(from: pokemonModel.base, for: pokemon)
        try updateAbilities(from: pokemonModel, for: pokemon)
        updateTypes(from: pokemonModel.type, for: pokemon)
        updateImages(from: pokemonModel.image, for: pokemon)
        try updateEvolutions(from: pokemonModel, for: pokemon)
        updateEggGroups(from: pokemonModel.profile.egg ?? [], for: pokemon)
    }

    private func updateProfile(from pokemonModel: PokemonModel, for pokemon: Pokemon) {
        let name = pokemon.name ?? Name(context: context)
        name.english = pokemonModel.name.english
        name.chinese = pokemonModel.name.chinese
        name.french = pokemonModel.name.french
        name.japanese = pokemonModel.name.japanese
        name.spanish = pokemonModel.name.spanish
        pokemon.name = name

        pokemon.id = Int16(pokemonModel.id)
        pokemon.pokemonDescription = pokemonModel.description
        pokemon.pokemonDescriptionSpanish = pokemonModel.descriptionSpanish
        pokemon.species = pokemonModel.species
        pokemon.speciesSpanish = pokemonModel.speciesSpanish
        pokemon.weight = pokemonModel.profile.weight
        pokemon.height = pokemonModel.profile.height
        pokemon.gender = pokemonModel.profile.gender.rawValue
        pokemon.region = pokemonModel.region
    }

    private func updateBaseStats(from basePoints: BasePoints?, for pokemon: Pokemon) {
        guard let basePoints else {
            return
        }

        let baseStats = pokemon.baseStats ?? BaseStats(context: context)
        baseStats.hp = Int16(basePoints.hp)
        baseStats.attack = Int16(basePoints.attack)
        baseStats.defense = Int16(basePoints.defense)
        baseStats.spAttack = Int16(basePoints.spAttack)
        baseStats.spDefense = Int16(basePoints.spDefense)
        baseStats.speed = Int16(basePoints.speed)
        baseStats.pokemon = pokemon
        pokemon.baseStats = baseStats
    }
    
    private func updateAbilities(from pokemonModel: PokemonModel, for pokemon: Pokemon) throws {
        deleteObjects(in: pokemon.ability)

        let abilities: [Ability] = try pokemonModel.profile.ability.map { abilityData in
            guard abilityData.count == 2 else {
                throw PokemonImportError.invalidAbility(pokemonID: pokemonModel.id)
            }
            let ability = Ability(context: context)
            ability.abilityName = abilityData[.zero]
            ability.isHidden = abilityData[.one]
            ability.pokemon = pokemon
            return ability
        }
        pokemon.ability = NSSet(array: abilities)
    }
    
    private func updateTypes(from types: [PokemonTypeEnum], for pokemon: Pokemon) {
        deleteObjects(in: pokemon.type?.set as NSSet?)

        let pokemonTypes: [PokemonType] = types.map { type in
            let pokemonType = PokemonType(context: context)
            pokemonType.typeName = type.rawValue
            return pokemonType
        }
        pokemon.type = NSOrderedSet(array: pokemonTypes)
    }
    
    private func updateImages(from image: ImageModel, for pokemon: Pokemon) {
        let images = pokemon.images ?? Images(context: context)
        images.spriteURL = image.sprite
        images.thumbnailURL = image.thumbnail
        images.hiresURL = image.hires
        pokemon.images = images
    }
    
    private func updateEvolutions(from pokemonModel: PokemonModel, for pokemon: Pokemon) throws {
        let evolution = pokemon.evolution ?? Evolution(context: context)
        evolution.pokemon = pokemon
        pokemon.evolution = evolution

        deleteObjects(in: evolution.nextEvolution)
        deleteObjects(in: evolution.previousEvolution)

        let nextEvolutions: [NextEvolution] = try (pokemonModel.evolution.next ?? []).map { data in
            let (id, method) = try evolutionStep(from: data, pokemonID: pokemonModel.id)
            let nextEvolution = NextEvolution(context: context)
            nextEvolution.pokemonId = id
            nextEvolution.method = method
            return nextEvolution
        }
        evolution.nextEvolution = NSSet(array: nextEvolutions)

        let previousEvolutions: [PreviousEvolution] = try pokemonModel.evolution.prev.map { data in
            let (id, method) = try evolutionStep(from: data, pokemonID: pokemonModel.id)
            let previousEvolution = PreviousEvolution(context: context)
            previousEvolution.pokemonId = id
            previousEvolution.method = method
            return [previousEvolution]
        } ?? []
        evolution.previousEvolution = NSSet(array: previousEvolutions)
    }

    private func evolutionStep(from data: [String], pokemonID: Int) throws -> (Int16, String) {
        guard data.count == 2, let id = Int16(data[.zero]) else {
            throw PokemonImportError.invalidEvolution(pokemonID: pokemonID)
        }
        return (id, data[.one])
    }
    
    private func updateEggGroups(from eggGroups: [PokemonEgg], for pokemon: Pokemon) {
        deleteObjects(in: pokemon.eggGroup)

        let eggGroupEntities: [EggGroup] = eggGroups.map { egg in
            let eggGroup = EggGroup(context: context)
            eggGroup.groupName = egg.rawValue
            eggGroup.pokemon = pokemon
            return eggGroup
        }
        pokemon.eggGroup = NSSet(array: eggGroupEntities)
    }

    /// The model doesn't cascade deletions, so replaced objects would stay in the store.
    private func deleteObjects(in relationship: NSSet?) {
        for case let object as NSManagedObject in relationship ?? [] {
            context.delete(object)
        }
    }
}

extension PokemonDataImporter {
    /// Imports bundled data without blocking the main thread.
    static func importData(
        from fileName: String,
        in bundle: Bundle = .main,
        stack: CoreDataStack = .shared,
        completion: @escaping (Result<Int, Error>) -> Void
    ) {
        DispatchQueue.global(qos: .utility).async {
            let context = stack.backgroundContext()

            context.perform {
                let result = Result {
                    let pokemonModels: [PokemonModel] = try load(fileName, in: bundle)
                    return try PokemonDataImporter(context: context).importPokemonData(pokemonModels)
                }
                if case .failure = result {
                    context.rollback()
                }
                DispatchQueue.main.async {
                    completion(result)
                }
            }
        }
    }
}
