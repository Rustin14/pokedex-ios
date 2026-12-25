//
//  PokedexFilterTests.swift
//  PokedexiOSTests
//

import Combine
import CoreData
import Foundation
import Testing
@testable import PokedexiOS

/// Filters the Pokédex included in the app.
@MainActor
@Suite(.serialized)
struct PokedexFilterTests {
    private static let imported = Result { try importBundledPokedex() }
    private let context: NSManagedObjectContext
    private let pokemon: [Pokemon]

    init() throws {
        context = try Self.imported.get()
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        pokemon = try context.fetch(request)
    }

    // MARK: Region and game

    @Test func aRegionKeepsItsPokemonWithTheirNationalNumber() throws {
        let sections = PokedexFilter(region: .hisui).sections(of: pokemon, query: "")

        let section = try #require(sections.first)
        #expect(sections.count == 1)
        #expect(section.title == nil)
        #expect(section.listings.map(\.number) == Array(899...905))
        #expect(section.listings.allSatisfy { $0.form == nil })
    }

    @Test func aGameUsesItsOrderAndNumbers() throws {
        let sections = PokedexFilter(game: .emerald).sections(of: pokemon, query: "")

        let listings = try #require(sections.first).listings
        #expect(sections.count == 1)
        #expect(listings.map(\.number) == Array(1...202))
        #expect(listings.first?.pokemon.name?.english == "Treecko")
    }

    @Test func aGameWithSeveralPokedexHasASectionForEachOne() {
        let sections = PokedexFilter(game: .scarletViolet).sections(of: pokemon, query: "")

        #expect(sections.map(\.title) == ["Paldea", "Kitakami", "Blueberry"])
        #expect(sections.map(\.listings.count) == [400, 200, 243])
    }

    @Test func regionGameAndSearchAreCombined() {
        let filter = PokedexFilter(region: .kanto, game: .emerald)

        let all = filter.sections(of: pokemon, query: "").flatMap(\.listings)
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { $0.pokemon.homeRegion == .kanto })

        let found = filter.sections(of: pokemon, query: "pikachu").flatMap(\.listings)
        #expect(found.map(\.number) == [156])
        #expect(PokedexFilter(region: .paldea, game: .emerald).sections(of: pokemon, query: "").isEmpty)
    }

    @Test func theNationalPokedexIsOnlyInTheGamesThatHaveIt() throws {
        let games = PokemonGame.allCases.filter { $0.lastNationalNumber != nil }
        #expect(games == [
            .rubySapphire, .fireRedLeafGreen, .emerald, .diamondPearl, .platinum, .heartGoldSoulSilver,
            .blackWhite, .black2White2, .xy, .omegaRubyAlphaSapphire, .brilliantDiamondShiningPearl
        ])

        for game in games {
            let last = try #require(game.lastNationalNumber)
            let own = PokedexFilter(game: game).sections(of: pokemon, query: "")
            let national = PokedexFilter(game: game, isNational: true).sections(of: pokemon, query: "")

            #expect(national.count == 1)
            #expect(national.first?.listings.map(\.number) == Array(1...last))
            // Nothing marked in its own Pokédex is missing from the national one.
            #expect(own.flatMap(\.listings).allSatisfy { $0.id <= last }, "\(game)")
        }

        // The rest keep their own.
        let kanto = PokedexFilter(game: .redBlue, isNational: true).sections(of: pokemon, query: "")
        #expect(kanto.map(\.listings.count) == [151])
    }

    // MARK: Regional forms

    @Test func arceusShowsTheGrowlitheOfHisui() throws {
        // The search also finds it by the name of the form.
        let listings = PokedexFilter(game: .legendsArceus)
            .sections(of: pokemon, query: "growlithe de hisui")
            .flatMap(\.listings)

        let growlithe = try #require(listings.first)
        #expect(listings.count == 1)
        #expect(growlithe.number == 150)
        #expect(growlithe.form?.englishName == "Hisuian Growlithe")
    }

    /// National numbers of the Pokémon that Serebii shows in a regional form in each Pokédex.
    @Test(arguments: [
        (PokemonGame.letsGo, [[]]),
        (.sunMoon, [[19, 20, 26, 27, 28, 37, 38, 50, 51, 52, 53, 74, 75, 76, 88, 89, 103, 105]]),
        (.ultraSunUltraMoon, [[19, 20, 26, 27, 28, 37, 38, 50, 51, 52, 53, 74, 75, 76, 88, 89, 103, 105]]),
        (.swordShield, [
            [52, 77, 78, 83, 110, 122, 222, 263, 264, 554, 555, 562, 618],
            [79, 80, 199],
            [77, 78, 122, 144, 145, 146, 263, 264, 554, 555]
        ]),
        (.legendsArceus, [[58, 59, 100, 101, 157, 211, 215, 503, 549, 570, 571, 628, 705, 706, 713, 724]]),
        (.scarletViolet, [
            [128, 194],
            [],
            [27, 28, 37, 38, 50, 51, 74, 75, 76, 79, 80, 88, 89, 103, 199, 211]
        ]),
        (.legendsZA, [[], []])
    ])
    func eachPokedexShowsItsRegionalForms(game: PokemonGame, expected: [[Int16]]) {
        let sections = PokedexFilter(game: game).sections(of: pokemon, query: "")

        let withForm = sections.map { section in
            section.listings.filter { $0.form != nil }.map(\.pokemon.id).sorted()
        }
        #expect(withForm == expected)
    }

    @Test func meowthHasTheFormOfEachGame() {
        let regions = [PokemonGame.sunMoon, .swordShield, .scarletViolet].map { game in
            PokedexFilter(game: game).sections(of: pokemon, query: "meowth").first?.listings.first?.form?.region
        }
        #expect(regions == ["Alola", "Galar", nil])
    }

    // MARK: List

    @Test func theListFollowsTheFilterAndCanBeCleared() {
        let viewModel = PokedexListViewModel(importer: CompletedImporter(), store: context)
        viewModel.fetchAllPokemons()
        #expect(viewModel.filteredSections == nil)

        viewModel.filter.game = .emerald
        #expect(viewModel.filteredSections?.first?.listings.count == 202)

        viewModel.filter.region = .paldea
        #expect(viewModel.filteredSections == [])

        viewModel.filter = PokedexFilter()
        #expect(viewModel.filteredSections == nil)
        #expect(viewModel.state == .content(pokemon))
    }

    // MARK: Caught

    @Test func eachGameHasItsOwnRecordAndAnImportKeepsIt() throws {
        let viewModel = GameCapturesViewModel(game: .emerald, store: context)
        #expect(viewModel.caught == [])

        viewModel.toggleCaught(252)
        viewModel.toggleCaught(25)
        viewModel.toggleCaught(25)
        #expect(viewModel.caught == [252])
        #expect(!context.hasChanges)

        let models: [PokemonModel] = try load("pokedex.json")
        try PokemonDataImporter(context: context).importPokemonData(models)
        viewModel.load()
        #expect(viewModel.caught == [252])

        // It shares its Pokédex with Emerald, but not the record.
        #expect(GameCapturesViewModel(game: .rubySapphire, store: context).caught == [])

        try context.setCaught(false, pokemonID: 252, in: .emerald)
        #expect(try context.caughtPokemon(in: .emerald).isEmpty)
    }

    @Test func theProgressCountsTheWholePokedexDuringASearch() async throws {
        let viewModel = PokedexListViewModel(
            importer: CompletedImporter(), store: context, filter: PokedexFilter(game: .emerald), searchDebounce: .zero
        )
        viewModel.fetchAllPokemons()
        viewModel.searchText = "pikachu"
        for await sections in viewModel.$filteredSections.values where sections?.first?.listings.count == 1 {
            break
        }

        // Bulbasaur isn't in this Pokédex.
        let progress = CaptureProgress(of: viewModel.gameSections, caught: [25, 252, 1])
        #expect(progress.caught == 2)
        #expect(progress.total == 202)
    }

    @Test func aPokemonInSeveralPokedexCountsOnceAndOnlyACompleteOneIs100Percent() {
        let sections = PokedexFilter(game: .scarletViolet).sections(of: pokemon, query: "")
        let ids = Set(sections.flatMap(\.listings).map(\.id))

        let complete = CaptureProgress(of: sections, caught: ids)
        #expect(complete.total == ids.count)
        #expect(complete.total < sections.map(\.listings.count).reduce(0, +))
        #expect(complete.percentage.contains("100"))
        #expect(CaptureProgress(of: sections, caught: ids.subtracting([25])).percentage.contains("99"))
        #expect(CaptureProgress(of: [], caught: []).fraction == 0)
    }

    @Test func aCaughtPokemonThatCannotBeSavedStaysAsItWas() {
        let store = FailingCaughtStore()
        let viewModel = GameCapturesViewModel(game: .emerald, store: store)

        viewModel.toggleCaught(252)

        #expect(viewModel.caught == [])
        #expect(viewModel.showSaveError)
    }

    /// The record is stored with these values, so changing one loses what the user marked.
    @Test func theStoredGamesDoNotChange() {
        #expect(PokemonGame.allCases.map(\.rawValue) == [
            "Red & Blue", "Yellow", "Gold & Silver", "Crystal", "Ruby & Sapphire", "FireRed & LeafGreen",
            "Emerald", "Diamond & Pearl", "Platinum", "HeartGold & SoulSilver", "Black & White",
            "Black 2 & White 2", "X & Y", "Omega Ruby & Alpha Sapphire", "Sun & Moon", "Ultra Sun & Ultra Moon",
            "Let’s Go, Pikachu! & Let’s Go, Eevee!", "Sword & Shield", "Brilliant Diamond & Shining Pearl",
            "Legends: Arceus", "Scarlet & Violet", "Legends: Z-A"
        ])
    }

    // MARK: Helpers

    private static func importBundledPokedex() throws -> NSManagedObjectContext {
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

        let models: [PokemonModel] = try load("pokedex.json")
        _ = try PokemonDataImporter(context: container.viewContext).importPokemonData(models)
        return container.viewContext
    }
}

@MainActor
private final class CompletedImporter: PokemonImporting {
    let status = PokemonImportStatus.completed
    let statusPublisher = Just(PokemonImportStatus.completed).eraseToAnyPublisher()

    func startImport() {}
}

private struct FailingCaughtStore: CaughtPokemonStoring {
    func caughtPokemon(in game: PokemonGame) throws -> Set<Int16> {
        []
    }

    func setCaught(_ isCaught: Bool, pokemonID: Int16, in game: PokemonGame) throws {
        throw CocoaError(.fileWriteOutOfSpace)
    }
}
