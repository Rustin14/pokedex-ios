//
//  PokemonCollectionStateTests.swift
//  PokedexiOSTests
//

import Combine
import CoreData
import Foundation
import Testing
@testable import PokedexiOS

@MainActor
@Suite(.serialized)
struct PokemonCollectionStateTests {
    // MARK: Shared rules

    @Test func searchIgnoresSurroundingSpacesAndCase() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur", "Pikachu"])

        let state = PokemonCollectionState(source: .loaded(pokemon), query: " pikachu ")

        #expect(state == .content([pokemon[1]]))
    }

    @Test func blankSearchShowsTheWholeCollection() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur", "Pikachu"])

        #expect(PokemonCollectionState(source: .loaded(pokemon), query: "   ") == .content(pokemon))
    }

    @Test func searchWithoutMatchesHasNoResults() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])

        let state = PokemonCollectionState(source: .loaded(pokemon), query: "Mew")

        #expect(state == .noResults(query: "Mew"))
    }

    @Test func emptyCollectionTakesPrecedenceOverSearch() {
        #expect(PokemonCollectionState(source: .loaded([]), query: "Pikachu") == .empty)
    }

    // MARK: Pokédex

    @Test(arguments: [PokemonImportStatus.notStarted, .inProgress])
    func pokedexLoadsUntilTheFirstImportEnds(status: PokemonImportStatus) {
        let importer = ImporterStub(status: status)
        let store = StoreStub()
        let viewModel = PokedexListViewModel(importer: importer, store: store)

        viewModel.fetchAllPokemons()

        #expect(viewModel.state == .loading)
    }

    @Test func pokedexShowsPokemonAsSoonAsTheImportEnds() throws {
        let importer = ImporterStub(status: .inProgress)
        let store = StoreStub()
        let viewModel = PokedexListViewModel(importer: importer, store: store)
        viewModel.fetchAllPokemons()

        let pokemon = try makePokemon(named: ["Bulbasaur"])
        store.result = .success(pokemon)
        importer.status = .completed

        #expect(viewModel.state == .content(pokemon))
    }

    @Test(arguments: [PokemonImportStatus.inProgress, .failed])
    func importNeverHidesAvailablePokemon(status: PokemonImportStatus) throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])
        let importer = ImporterStub(status: status)
        let viewModel = PokedexListViewModel(importer: importer, store: StoreStub(.success(pokemon)))

        viewModel.fetchAllPokemons()

        #expect(viewModel.state == .content(pokemon))
        #expect(!viewModel.showError)
    }

    @Test func importFailureBeforeTheScreenExistsIsShownAndCanBeRetried() {
        let importer = ImporterStub(status: .failed)
        let viewModel = PokedexListViewModel(importer: importer, store: StoreStub())
        viewModel.fetchAllPokemons()
        #expect(viewModel.state == .failed)

        viewModel.retry()

        #expect(importer.startCount == 1)
        #expect(viewModel.state == .loading)
    }

    @Test func emptyPokedexCanImportAgain() {
        let importer = ImporterStub(status: .completed)
        let viewModel = PokedexListViewModel(importer: importer, store: StoreStub())
        viewModel.fetchAllPokemons()
        #expect(viewModel.state == .empty)

        viewModel.importAgain()

        #expect(importer.startCount == 1)
        #expect(viewModel.state == .loading)
    }

    @Test func pokedexReadFailureIsRetriedWithoutImporting() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])
        let importer = ImporterStub(status: .completed)
        let store = StoreStub(.failure(StubError()))
        let viewModel = PokedexListViewModel(importer: importer, store: store)
        viewModel.fetchAllPokemons()
        #expect(viewModel.state == .failed)
        #expect(!viewModel.showError)

        store.result = .success(pokemon)
        viewModel.retry()

        #expect(viewModel.state == .content(pokemon))
        #expect(importer.startCount == 0)
    }

    @Test func pokedexReadFailureKeepsContentAndShowsAlert() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])
        let store = StoreStub(.success(pokemon))
        let viewModel = PokedexListViewModel(importer: ImporterStub(status: .completed), store: store)
        viewModel.fetchAllPokemons()

        store.result = .failure(StubError())
        viewModel.fetchAllPokemons()

        #expect(viewModel.state == .content(pokemon))
        #expect(viewModel.showError)
    }

    @Test func aGameWithoutDataWaitsForTheImport() throws {
        let pokemon = try makePokemon(named: ["Treecko"])
        let importer = ImporterStub(status: .inProgress)
        let viewModel = PokedexListViewModel(
            importer: importer, store: StoreStub(.success(pokemon)), filter: PokedexFilter(game: .emerald)
        )
        viewModel.fetchAllPokemons()
        #expect(viewModel.state == .loading)
        #expect(viewModel.filteredSections == nil)

        importer.status = .failed
        #expect(viewModel.state == .failed)
        #expect(viewModel.filteredSections == nil)

        let context = try #require(pokemon[0].managedObjectContext)
        let entry = PokedexEntry(context: context)
        entry.pokedex = "hoenn"
        entry.number = 1
        entry.pokemon = pokemon[0]
        importer.status = .completed
        #expect(viewModel.filteredSections?.first?.listings.map(\.number) == [1])

        // With data, a region without matches isn't a failure.
        importer.status = .failed
        viewModel.filter.region = .paldea
        #expect(viewModel.filteredSections == [])
    }

    @Test func typingIsDelayedButClearingIsImmediate() async throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])
        let viewModel = PokedexListViewModel(
            importer: ImporterStub(status: .completed),
            store: StoreStub(.success(pokemon)),
            searchDebounce: .milliseconds(20)
        )
        viewModel.fetchAllPokemons()

        viewModel.searchText = "Mew"
        #expect(viewModel.state == .content(pokemon))

        for _ in 0..<200 where viewModel.state != .noResults(query: "Mew") {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(viewModel.state == .noResults(query: "Mew"))

        viewModel.searchText = ""
        #expect(viewModel.state == .content(pokemon))
    }

    // MARK: Favorites

    @Test func favoritesOnlyIncludeMarkedPokemon() throws {
        let context = try makeContext()
        let pokemon = try makePokemon(named: ["Bulbasaur", "Pikachu"], in: context)
        let viewModel = PokemonFavoritesViewModel(store: context)
        #expect(viewModel.state == .loading)

        viewModel.fetchFavoritePokemon()
        #expect(viewModel.state == .empty)

        pokemon[1].isFavorite = true
        viewModel.fetchFavoritePokemon()
        #expect(viewModel.state == .content([pokemon[1]]))
    }

    @Test func favoritesReadFailureCanBeRetried() {
        let store = StoreStub(.failure(StubError()))
        let viewModel = PokemonFavoritesViewModel(store: store)
        viewModel.fetchFavoritePokemon()
        #expect(viewModel.state == .failed)
        #expect(!viewModel.showError)

        store.result = .success([])
        viewModel.fetchFavoritePokemon()
        #expect(viewModel.state == .empty)
    }

    @Test func favoritesReadFailureKeepsContentAndShowsAlert() throws {
        let pokemon = try makePokemon(named: ["Bulbasaur"])
        let store = StoreStub(.success(pokemon))
        let viewModel = PokemonFavoritesViewModel(store: store)
        viewModel.fetchFavoritePokemon()

        store.result = .failure(StubError())
        viewModel.fetchFavoritePokemon()

        #expect(viewModel.state == .content(pokemon))
        #expect(viewModel.showError)
    }

    // MARK: Import service

    @Test func importVersionIsSavedOnlyAfterSuccess() async throws {
        let suiteName = "PokemonImportServiceTests"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var results: [Result<Int, Error>] = [.failure(StubError()), .success(1)]
        let service = PokemonImportService(userDefaults: defaults) { completion in
            completion(results.removeFirst())
        }

        service.importIfNeeded()
        #expect(service.status == .inProgress)
        await waitUntil(service, reaches: .failed)
        #expect(service.status == .failed)
        #expect(defaults.integer(forKey: PokemonImportService.versionKey) == 0)

        service.startImport()
        await waitUntil(service, reaches: .completed)
        #expect(service.status == .completed)
        #expect(
            defaults.integer(forKey: PokemonImportService.versionKey) == PokemonImportService.currentVersion
        )
    }

    // MARK: Helpers

    private func waitUntil(_ service: PokemonImportService, reaches status: PokemonImportStatus) async {
        for _ in 0..<200 where service.status != status {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func makeContext() throws -> NSManagedObjectContext {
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

    private func makePokemon(
        named names: [String],
        in context: NSManagedObjectContext? = nil
    ) throws -> [Pokemon] {
        let context = try context ?? makeContext()
        // Unsaved objects only hold a weak reference to their context.
        ContextRetainer.contexts.append(context)

        return names.enumerated().map { index, englishName in
            let pokemon = Pokemon(context: context)
            pokemon.id = Int16(index + 1)
            let name = Name(context: context)
            name.english = englishName
            pokemon.name = name
            return pokemon
        }
    }
}

@MainActor
private enum ContextRetainer {
    static var contexts: [NSManagedObjectContext] = []
}

private struct StubError: Error {}

private final class StoreStub: PokemonFetching {
    var result: Result<[Pokemon], Error>

    init(_ result: Result<[Pokemon], Error> = .success([])) {
        self.result = result
    }

    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon] {
        try result.get()
    }

    func refreshAllObjects() {}
}

@MainActor
private final class ImporterStub: PokemonImporting {
    @Published var status: PokemonImportStatus
    private(set) var startCount = 0

    var statusPublisher: AnyPublisher<PokemonImportStatus, Never> {
        $status.eraseToAnyPublisher()
    }

    init(status: PokemonImportStatus) {
        self.status = status
    }

    func startImport() {
        startCount += 1
        status = .inProgress
    }
}
