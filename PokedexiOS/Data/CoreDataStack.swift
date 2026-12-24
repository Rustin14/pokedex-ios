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
            "evolution.nextEvolution", "evolution.previousEvolution", "forms", "pokedexEntries"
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
        if let basePoints = pokemonModel.base {
            pokemon.baseStats = updated(pokemon.baseStats, from: basePoints)
        }
        // Stores migrated from older models have this side empty.
        pokemon.baseStats?.pokemon = pokemon
        deleteObjects(in: pokemon.ability)
        pokemon.ability = try makeAbilities(from: pokemonModel.profile.ability, pokemonID: pokemonModel.id)
        deleteObjects(in: pokemon.type?.set as NSSet?)
        pokemon.type = makeTypes(from: pokemonModel.type)
        pokemon.images = updated(pokemon.images, from: pokemonModel.image)
        pokemon.images?.pokemon = pokemon
        try updateEvolutions(from: pokemonModel, for: pokemon)
        updateEggGroups(from: pokemonModel.profile.egg ?? [], for: pokemon)
        try updateForms(from: pokemonModel.forms ?? [], for: pokemon)
        updatePokedexEntries(from: pokemonModel.pokedexNumbers ?? [:], for: pokemon)
    }

    private func updateProfile(from pokemonModel: PokemonModel, for pokemon: Pokemon) {
        let name = pokemon.name ?? Name(context: context)
        name.english = pokemonModel.name.english
        name.chinese = pokemonModel.name.chinese
        name.french = pokemonModel.name.french
        name.japanese = pokemonModel.name.japanese
        name.spanish = pokemonModel.name.spanish
        // Stores migrated from older models have this side empty.
        name.pokemon = pokemon
        pokemon.name = name

        pokemon.id = Int16(pokemonModel.id)
        pokemon.pokemonDescription = pokemonModel.description
        pokemon.pokemonDescriptionSpanish = pokemonModel.descriptionSpanish
        pokemon.species = pokemonModel.species
        pokemon.speciesSpanish = pokemonModel.speciesSpanish
        pokemon.weight = pokemonModel.profile.weight
        pokemon.height = pokemonModel.profile.height
        pokemon.gender = pokemonModel.profile.gender.rawValue
        pokemon.region = pokemonModel.region.rawValue
    }

    private func updated(_ current: BaseStats?, from basePoints: BasePoints) -> BaseStats {
        let baseStats = current ?? BaseStats(context: context)
        baseStats.hp = Int16(basePoints.hp)
        baseStats.attack = Int16(basePoints.attack)
        baseStats.defense = Int16(basePoints.defense)
        baseStats.spAttack = Int16(basePoints.spAttack)
        baseStats.spDefense = Int16(basePoints.spDefense)
        baseStats.speed = Int16(basePoints.speed)
        return baseStats
    }
    
    private func makeAbilities(from data: [[String]], pokemonID: Int) throws -> NSSet {
        let abilities: [Ability] = try data.map { abilityData in
            guard abilityData.count == 2 else {
                throw PokemonImportError.invalidAbility(pokemonID: pokemonID)
            }
            let ability = Ability(context: context)
            ability.abilityName = abilityData[.zero]
            ability.isHidden = abilityData[.one]
            return ability
        }
        return NSSet(array: abilities)
    }
    
    private func makeTypes(from types: [PokemonTypeEnum]) -> NSOrderedSet {
        let pokemonTypes: [PokemonType] = types.map { type in
            let pokemonType = PokemonType(context: context)
            pokemonType.typeName = type.rawValue
            return pokemonType
        }
        return NSOrderedSet(array: pokemonTypes)
    }
    
    private func updated(_ current: Images?, from image: ImageModel) -> Images {
        let images = current ?? Images(context: context)
        images.spriteURL = image.sprite
        images.thumbnailURL = image.thumbnail
        images.hiresURL = image.hires
        return images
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

    /// The new forms replace the previous ones, so nothing chosen by the user can be kept in them.
    private func updateForms(from formModels: [PokemonFormModel], for pokemon: Pokemon) throws {
        deleteObjects(in: pokemon.forms)

        let forms: [PokemonForm] = try formModels.map { formModel in
            let form = PokemonForm(context: context)
            form.id = Int16(formModel.id)
            form.region = formModel.region.rawValue
            form.englishName = formModel.name.english
            form.spanishName = formModel.name.spanish
            form.height = formModel.height
            form.weight = formModel.weight
            form.type = makeTypes(from: formModel.type)
            form.baseStats = updated(nil, from: formModel.base)
            form.ability = try makeAbilities(from: formModel.ability, pokemonID: formModel.id)
            form.images = updated(nil, from: formModel.image)
            return form
        }
        pokemon.forms = NSSet(array: forms)
    }

    /// As with the forms, nothing chosen by the user can be kept in the entries.
    private func updatePokedexEntries(from numbers: [String: Int], for pokemon: Pokemon) {
        deleteObjects(in: pokemon.pokedexEntries)

        let entries: [PokedexEntry] = numbers.map { pokedex, number in
            let entry = PokedexEntry(context: context)
            entry.pokedex = pokedex
            entry.number = Int16(number)
            return entry
        }
        pokemon.pokedexEntries = NSSet(array: entries)
    }

    /// Replacing a relationship doesn't delete its previous objects, so they would stay in the store.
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
