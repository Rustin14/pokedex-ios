//
//  PokemonDashboardTests.swift
//  PokedexiOSTests
//

import Combine
import CoreData
import Foundation
import Testing
import UIKit
@testable import PokedexiOS

@MainActor
@Suite(.serialized)
struct PokemonDashboardTests {
    private let context: NSManagedObjectContext

    init() throws {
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
        context = container.viewContext
    }

    // MARK: Content

    @Test func thereIsNoDashboardWithoutPokemon() {
        #expect(PokemonDashboard(pokemon: [], date: .now) == nil)
    }

    @Test func featuredPokemonChangesDailyButNotDuringTheDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let pokemon = (1...1025).map { makePokemon(id: $0) }
        let morning = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 8)))
        let night = try #require(calendar.date(byAdding: .hour, value: 15, to: morning))
        let nextDay = try #require(calendar.date(byAdding: .day, value: 1, to: morning))

        let featured = [morning, night, nextDay].map {
            PokemonDashboard(pokemon: pokemon, date: $0, calendar: calendar)?.featured
        }

        #expect(featured[0] == featured[1])
        #expect(featured[0] != featured[2])
    }

    @Test func regionsFollowThePokedexOrder() throws {
        let pokemon = [
            makePokemon(id: 1, region: "Kanto"),
            makePokemon(id: 2, region: "Kanto"),
            makePokemon(id: 152, region: "Johto"),
            makePokemon(id: 252, region: nil)
        ]

        let dashboard = try #require(PokemonDashboard(pokemon: pokemon, date: .now))

        #expect(dashboard.regions.map(\.id) == ["Kanto", "Johto"])
        #expect(dashboard.regions.map(\.pokemon.count) == [2, 1])
    }

    @Test func pokemonWithTwoTypesAppearInBoth() throws {
        let bulbasaur = makePokemon(id: 1, types: ["Poison", "Grass"])
        let ekans = makePokemon(id: 23, types: ["Poison"])

        let dashboard = try #require(PokemonDashboard(pokemon: [bulbasaur, ekans], date: .now))

        #expect(dashboard.types == [
            PokemonGroup(id: "Grass", pokemon: [bulbasaur]),
            PokemonGroup(id: "Poison", pokemon: [bulbasaur, ekans])
        ])
    }

    // MARK: View model

    @Test func failedImportShowsTheFailure() {
        let viewModel = makeViewModel(status: .failed)

        viewModel.load()

        #expect(viewModel.state == .failed)
    }

    @Test func togglingAFavoriteSavesItAndUpdatesTheDashboard() throws {
        let pokemon = makePokemon(id: 25)
        try context.save()
        let viewModel = makeViewModel(status: .completed)
        viewModel.load()

        viewModel.toggleFavorite(pokemon)

        guard case .content(let dashboard) = viewModel.state else {
            Issue.record("The dashboard has no content")
            return
        }
        #expect(dashboard.favorites == [pokemon])
        #expect(!context.hasChanges)
        #expect(!viewModel.showError)
    }

    @Test func featuredPokemonChangesAtMidnightWithTheAppOpen() throws {
        (1...10).forEach { _ = makePokemon(id: $0) }
        let notificationCenter = NotificationCenter()
        var today = Date.now
        let viewModel = PokemonDashboardViewModel(
            pokedex: makePokedex(status: .completed),
            now: { today },
            notificationCenter: notificationCenter
        )
        viewModel.load()
        let before = try #require(viewModel.state.dashboard).featured

        today = try #require(Calendar.current.date(byAdding: .day, value: 1, to: today))
        notificationCenter.post(name: UIApplication.significantTimeChangeNotification, object: nil)

        #expect(viewModel.state.dashboard?.featured != before)
    }

    // MARK: Failed reads

    @Test func aFailedReadWithContentIsReportedAndKeepsTheContent() {
        _ = makePokemon(id: 1, types: ["Grass"])
        let store = UnreliableStore(context: context)
        let importer = DashboardImporterStub(status: .completed)
        let home = PokemonDashboardViewModel(pokedex: PokedexListViewModel(importer: importer, store: store))
        let search = PokemonSearchViewModel(pokedex: PokedexListViewModel(importer: importer, store: store))
        home.load()
        search.load()
        let homeState = home.state
        let searchState = search.state
        #expect(!home.showReadError)
        #expect(!search.showReadError)

        store.fails = true
        for _ in 1...2 {
            // The second time checks that it is also reported after closing the first alert.
            home.showReadError = false
            search.showReadError = false
            home.load()
            search.load()

            #expect(home.showReadError)
            #expect(search.showReadError)
        }
        #expect(home.state == homeState)
        #expect(search.state == searchState)
    }

    // MARK: Failed saves

    @Test func aFavoriteThatCannotBeSavedStaysAsItWas() {
        let failingContext = FailingContext(concurrencyType: .mainQueueConcurrencyType)
        failingContext.persistentStoreCoordinator = context.persistentStoreCoordinator
        let pokemon = Pokemon(context: failingContext)
        pokemon.region = .empty
        let detail = PokemonDetailViewModel(pokemon: pokemon)
        let dashboard = makeViewModel(status: .completed)

        detail.toggleFavorite()
        #expect(!pokemon.isFavorite)
        #expect(detail.showError)

        dashboard.toggleFavorite(pokemon)
        #expect(!pokemon.isFavorite)
        #expect(dashboard.showError)
    }

    // MARK: Search

    @Test func searchOffersTheTypesUntilTheResultsAreReady() async throws {
        _ = makePokemon(id: 1, types: ["Grass"])
        let viewModel = PokemonSearchViewModel(pokedex: makePokedex(status: .completed))
        viewModel.load()
        let types = viewModel.state
        #expect(types == .types(PokemonGroup.types(of: try context.fetch(Pokemon.fetchRequest()))))

        viewModel.searchText = "zzz"
        #expect(viewModel.state == types)

        for _ in 0..<100 where viewModel.state == types {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(viewModel.state == .collection(.noResults(query: "zzz")))
    }

    @Test func searchTypesIncludeThePokemonImportedLater() {
        let first = makePokemon(id: 1, types: ["Grass"])
        let importer = DashboardImporterStub(status: .inProgress)
        let viewModel = PokemonSearchViewModel(pokedex: PokedexListViewModel(importer: importer, store: context))
        viewModel.load()
        #expect(viewModel.state == .types([PokemonGroup(id: "Grass", pokemon: [first])]))

        let second = makePokemon(id: 906, types: ["Grass"])
        viewModel.load()

        #expect(viewModel.state == .types([PokemonGroup(id: "Grass", pokemon: [first, second])]))
    }

    // MARK: Helpers

    private func makePokedex(status: PokemonImportStatus) -> PokedexListViewModel {
        PokedexListViewModel(importer: DashboardImporterStub(status: status), store: context)
    }

    private func makeViewModel(status: PokemonImportStatus) -> PokemonDashboardViewModel {
        PokemonDashboardViewModel(pokedex: makePokedex(status: status))
    }

    private func makePokemon(id: Int, region: String? = "Kanto", types: [String] = []) -> Pokemon {
        let pokemon = Pokemon(context: context)
        pokemon.id = Int16(id)
        pokemon.region = region
        pokemon.type = NSOrderedSet(array: types.map { name in
            let type = PokemonType(context: context)
            type.typeName = name
            return type
        })
        return pokemon
    }
}

private extension PokemonDashboardViewModel.State {
    var dashboard: PokemonDashboard? {
        guard case .content(let dashboard) = self else {
            return nil
        }
        return dashboard
    }
}

private final class UnreliableStore: PokemonFetching {
    var fails = false
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon] {
        if fails {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try context.fetch(request)
    }

    func refreshAllObjects() {}
}

private final class FailingContext: NSManagedObjectContext, @unchecked Sendable {
    override func save() throws {
        throw CocoaError(.fileWriteOutOfSpace)
    }
}

@MainActor
private final class DashboardImporterStub: PokemonImporting {
    @Published var status: PokemonImportStatus

    var statusPublisher: AnyPublisher<PokemonImportStatus, Never> {
        $status.eraseToAnyPublisher()
    }

    init(status: PokemonImportStatus) {
        self.status = status
    }

    func startImport() {}
}
