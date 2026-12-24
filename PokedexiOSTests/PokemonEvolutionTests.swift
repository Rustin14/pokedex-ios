//
//  PokemonEvolutionTests.swift
//  PokedexiOSTests
//

import CoreData
import Foundation
import Testing
@testable import PokedexiOS

@Suite(.serialized)
@MainActor
struct PokemonEvolutionTests {
    private let context: NSManagedObjectContext

    init() throws {
        let coordinator = NSPersistentStoreCoordinator(
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
        _ = try coordinator.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil)
        context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
    }

    // MARK: Line

    /// Poliwag, Poliwhirl, Poliwrath and Politoed.
    @Test(arguments: [60, 61, 62, 186])
    func theWholeLineIsTheSameFromAnyOfItsPokemon(id: Int16) throws {
        try importPokedex(ids: [60, 61, 62, 186, 1])

        let line = try pokemon(id).evolutionLine(in: context)

        #expect(line.map(\.pokemon.id) == [60, 61, 62, 186])
        #expect(line.map(\.previous?.id) == [nil, 60, 61, 61])
        #expect(line.map(\.depth) == [0, 1, 2, 2])
        #expect(line.map(\.method) == [nil, "Level 25", "use Water Stone", "trade holding Kings Rock"])
    }

    @Test func eachBranchIsFollowedByItsOwnEvolutions() throws {
        // Wurmple evolves into Silcoon and Cascoon, and each of them evolves again.
        try importPokedex(ids: 265...269)

        #expect(try pokemon(269).evolutionLine(in: context).map(\.pokemon.id) == [265, 266, 267, 268, 269])
    }

    @Test func aPokemonThatDoesNotEvolveIsAlone() throws {
        try importPokedex(ids: [128])

        #expect(try pokemon(128).evolutionLine(in: context).map(\.pokemon.id) == [128])
    }

    @Test func missingPokemonAreSkipped() throws {
        try importPokedex(ids: [2])

        #expect(try pokemon(2).evolutionLine(in: context).map(\.pokemon.id) == [2])
    }

    @Test func aCircularLineEnds() throws {
        try importPokedex(ids: [1, 2])
        let previous = PreviousEvolution(context: context)
        previous.pokemonId = 2
        try pokemon(1).evolution?.previousEvolution = [previous]

        #expect(try pokemon(2).evolutionLine(in: context).map(\.pokemon.id) == [1, 2])
    }

    // MARK: Detail

    @Test func theDetailCanRetryTheEvolutions() throws {
        try importPokedex(ids: [1, 2, 3])
        let store = FailingOnceStore(context: context)
        let viewModel = PokemonDetailViewModel(pokemon: try pokemon(1), store: store)
        #expect(viewModel.evolutions == nil)

        viewModel.loadEvolutions()

        #expect(viewModel.evolutions?.map(\.pokemon.id) == [1, 2, 3])
    }

    // MARK: Regional forms

    @Test func eachFormHasItsOwnTypesAndWeaknesses() throws {
        try importPokedex(ids: [1, 52])
        let meowth = try pokemon(52)
        let forms = meowth.regionalForms

        #expect(try pokemon(1).regionalForms.isEmpty)
        #expect(forms.map { $0.localizedName(in: .spanish) } == ["Meowth de Alola", "Meowth de Galar"])
        #expect(forms.map(\.types) == [[.dark], [.steel]])
        let weaknesses = ([meowth.types] + forms.map(\.types)).map { types in
            PokemonTypeEnum.defenseMatchups(of: types).first
        }
        #expect(weaknesses == [
            TypeMatchup(multiplier: 2, types: [.fighting]),
            TypeMatchup(multiplier: 2, types: [.bug, .fairy, .fighting]),
            TypeMatchup(multiplier: 2, types: [.fighting, .fire, .ground])
        ])
    }

    // MARK: Texts

    @Test(arguments: ["en", "es"])
    func everyMethodAndAbilityIsTranslated(localization: String) throws {
        let bundle = try bundle(localization)
        let pokedex: [PokemonModel] = try load("pokedex.json")

        // Without the level, which has its own text.
        let methods = pokedex.compactMap(\.evolution.prev?.last)
            .map { $0.replacing(/^Level \d+(, )?/, with: "") }
            .filter { !$0.isEmpty }
        for method in Set(methods) {
            #expect(isTranslated(method, table: "EvolutionMethods", in: bundle), "\(method)")
        }
        for ability in Set(pokedex.flatMap(\.profile.ability).compactMap(\.first)) {
            #expect(isTranslated(ability, table: "Abilities", in: bundle), "\(ability)")
            #expect(isTranslated(ability, table: "AbilityDescriptions", in: bundle), "\(ability)")
        }
    }

    @Test(arguments: [
        ("Level 16", "Nivel 16"),
        ("Level 20, Daytime", "Nivel 20, de día"),
        ("use Fire Stone", "Usar una Piedra Fuego"),
        ("Special", "Método especial"),
        ("a new method", "a new method")
    ])
    func methodsAreShownInSpanish(method: String, expected: String) throws {
        #expect(EvolutionMethod.localized(method, in: try bundle("es")) == expected)
    }

    @Test func theProfileFollowsTheLanguage() throws {
        try importPokedex(ids: [1])
        let bulbasaur = try pokemon(1)
        let spanish = Locale(identifier: "es_ES")

        #expect(bulbasaur.localizedHeight(locale: spanish) == "0,7 m")
        #expect(bulbasaur.localizedWeight(locale: spanish) == "6,9 kg")
        // The measures aren't converted to feet and pounds.
        #expect(bulbasaur.localizedHeight(locale: Locale(identifier: "en_US")) == "0.7 m")
        #expect(bulbasaur.localizedAbilities(in: try bundle("es")) == [
            PokemonAbility(
                name: "Espesura",
                description: "Potencia sus movimientos de tipo Planta cuando le quedan pocos PS.",
                isHidden: false
            ),
            PokemonAbility(
                name: "Clorofila", description: "Aumenta su Velocidad cuando hace sol.", isHidden: true
            )
        ])
    }

    // MARK: Helpers

    private func importPokedex(ids: some Sequence<Int>) throws {
        let pokedex: [PokemonModel] = try load("pokedex.json")
        let ids = Set(ids)
        try PokemonDataImporter(context: context).importPokemonData(pokedex.filter { ids.contains($0.id) })
    }

    private func pokemon(_ id: Int16) throws -> Pokemon {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", id)
        return try #require(try context.fetch(request).first)
    }

    private func bundle(_ localization: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    private func isTranslated(_ key: String, table: String, in bundle: Bundle) -> Bool {
        bundle.localizedString(forKey: key, value: "missing", table: table) != "missing"
    }
}

@MainActor
private final class FailingOnceStore: @preconcurrency PokemonFetching {
    private let context: NSManagedObjectContext
    private var hasFailed = false

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon] {
        guard hasFailed else {
            hasFailed = true
            throw CocoaError(.fileReadUnknown)
        }
        return try context.fetch(request)
    }

    func refreshAllObjects() {}
}
