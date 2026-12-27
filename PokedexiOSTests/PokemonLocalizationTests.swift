//
//  PokemonLocalizationTests.swift
//  PokedexiOSTests
//

import CoreData
import Foundation
import Testing
@testable import PokedexiOS

@Suite(.serialized)
@MainActor
struct PokemonLocalizationTests {
    private let context: NSManagedObjectContext

    init() {
        context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = NSPersistentStoreCoordinator(
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
    }

    // MARK: Language

    @Test(arguments: [
        ("es", PokemonLanguage.spanish), ("es-MX", .spanish), ("en", .english), ("fr", .english), (nil, .english)
    ] as [(String?, PokemonLanguage)])
    func languageFollowsTheLocalizationOfTheApp(localization: String?, expected: PokemonLanguage) {
        #expect(PokemonLanguage(localization: localization) == expected)
    }

    @Test func textsUseTheRequestedLanguage() {
        let pokemon = makeGreatTusk()

        #expect(pokemon.localizedName(in: .spanish) == "Colmilargo")
        #expect(pokemon.localizedSpecies(in: .spanish) == "Pokémon Paradoja")
        #expect(pokemon.localizedDescription(in: .spanish) == "Una descripción.")
        #expect(pokemon.localizedName(in: .english) == "Great Tusk")
        #expect(pokemon.localizedSpecies(in: .english) == "Paradox Pokémon")
        #expect(pokemon.localizedDescription(in: .english) == "A description.")
    }

    @Test(arguments: [nil, ""])
    func missingTranslationsUseEnglish(translation: String?) {
        let pokemon = makeGreatTusk()
        pokemon.name?.spanish = translation
        pokemon.speciesSpanish = translation
        pokemon.pokemonDescriptionSpanish = translation

        #expect(pokemon.localizedName(in: .spanish) == "Great Tusk")
        #expect(pokemon.localizedSpecies(in: .spanish) == "Paradox Pokémon")
        #expect(pokemon.localizedDescription(in: .spanish) == "A description.")
    }

    @Test(arguments: ["en", "es"])
    func everyTypeIsTranslated(localization: String) throws {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        for type in PokemonTypeEnum.allCases {
            let text = bundle.localizedString(forKey: type.rawValue, value: "missing", table: nil)
            #expect(text != "missing", "\(type.rawValue)")
        }
    }

    @Test(arguments: ["en", "es"])
    func everyGameIsTranslated(localization: String) throws {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        for game in PokemonGame.allCases {
            let text = bundle.localizedString(forKey: game.rawValue, value: "missing", table: nil)
            #expect(text != "missing", "\(game.rawValue)")
            let initials = bundle.localizedString(forKey: game.rawValue, value: "missing", table: "GameInitials")
            #expect(initials.count <= 4, "\(game.rawValue)")
        }
    }

    @Test(arguments: ["en", "es"])
    func settingsAndMapsAreTranslated(localization: String) throws {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let keys = ["Settings", "Theme", "Use System Theme", "Dark Mode", "Loading map…", "Couldn't load the map"]

        for key in keys {
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) != "missing", "\(key)")
        }
    }

    @Test(arguments: ["en", "es"])
    func theTypeChartIsTranslated(localization: String) throws {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let keys = [
            "Type Chart",
            "Strengths and weaknesses of each type",
            "Choose a type to see its strengths and weaknesses.",
            "Damage dealt by moves of this type",
            "Damage taken by Pokémon of this type",
            "Damage is normal (×1) for the types not shown.",
            "Double damage (×2)",
            "Half damage (×½)",
            "No damage (×0)"
        ]

        for key in keys {
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) != "missing", "\(key)")
        }
    }

    @Test(arguments: ["en", "es"])
    func theNaturesAreTranslated(localization: String) throws {
        let path = try #require(Bundle.main.path(forResource: localization, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let keys = [
            "Natures",
            "The statistic each one raises and lowers",
            "Raised by 10%",
            "Sp. Atk",
            "Sp. Def",
            "Neutral",
            "These natures don't change any statistic.",
            "Raises %@",
            "Lowers %@"
        ] + PokemonNature.allCases.map(\.rawValue) + PokemonNature.Statistic.allCases.map(\.rawValue)

        for key in keys {
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) != "missing", "\(key)")
        }
    }

    @Test func bothLanguagesHaveTheSameTexts() throws {
        let keys = try ["en", "es"].map { localization in
            let url = try #require(Bundle.main.url(
                forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: localization
            ))
            return Set(try #require(NSDictionary(contentsOf: url) as? [String: String]).keys)
        }

        #expect(keys[0].symmetricDifference(keys[1]) == [])
    }

    // MARK: Search

    @Test(arguments: ["Colmilargo", "great tusk", "COLMI"])
    func searchFindsBothNames(query: String) {
        let pokemon = makeGreatTusk()

        #expect(PokemonCollectionState(source: .loaded([pokemon]), query: query) == .content([pokemon]))
    }

    @Test func thePickerAlsoFindsTheWholeNumber() {
        let pokemon = makeGreatTusk()
        pokemon.id = 984

        #expect(["", "tusk", "984", "#984"].allSatisfy(pokemon.matchesNameOrNumber))
        #expect(!pokemon.matchesNameOrNumber("98"))
    }

    @Test func searchIgnoresAccents() {
        let pokemon = makeGreatTusk()
        pokemon.name?.spanish = "Código Cero"

        #expect(pokemon.matchesName("codigo cero"))
        #expect(!pokemon.matchesName("Colmilargo"))
    }

    // MARK: Helpers

    private func makeGreatTusk() -> Pokemon {
        let name = Name(context: context)
        name.english = "Great Tusk"
        name.spanish = "Colmilargo"

        let pokemon = Pokemon(context: context)
        pokemon.name = name
        pokemon.species = "Paradox Pokémon"
        pokemon.speciesSpanish = "Pokémon Paradoja"
        pokemon.pokemonDescription = "A description."
        pokemon.pokemonDescriptionSpanish = "Una descripción."
        return pokemon
    }
}
