//
//  RegionMapTests.swift
//  PokedexiOSTests
//

import CoreData
import Testing
import UIKit
@testable import PokedexiOS

@Suite(.serialized)
@MainActor
struct RegionMapTests {
    private let context: NSManagedObjectContext

    init() {
        context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = NSPersistentStoreCoordinator(
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
    }

    // MARK: Detail

    @Test func theMapIsShownWhenItLoads() async {
        let image = UIImage()
        let viewModel = makeViewModel(loader: MapLoaderStub(results: [.success(image)]))
        #expect(viewModel.map == .loading)

        await waitUntilLoaded(viewModel)

        #expect(viewModel.map == .loaded(image))
    }

    @Test func aFailedMapCanBeRetried() async {
        let image = UIImage()
        let viewModel = makeViewModel(
            loader: MapLoaderStub(results: [.failure(URLError(.notConnectedToInternet)), .success(image)])
        )
        await waitUntilLoaded(viewModel)
        #expect(viewModel.map == .failed)

        viewModel.loadMap()
        #expect(viewModel.map == .loading)
        await waitUntilLoaded(viewModel)

        #expect(viewModel.map == .loaded(image))
    }

    @Test func aMapAlreadyLoadedIsShownRightAway() {
        let image = UIImage()

        #expect(makeViewModel(loader: MapLoaderStub(cached: image)).map == .loaded(image))
    }

    @Test func anUnknownRegionHasNoMap() {
        #expect(makeViewModel(region: "Orre", loader: MapLoaderStub()).map == .unavailable)
    }

    @Test func theMapIsLoadedWhenAnImportAddsTheRegion() async throws {
        let image = UIImage()
        let pokemon = try makeSavedPokemon(region: nil)
        let viewModel = PokemonDetailViewModel(
            pokemon: pokemon, mapLoader: MapLoaderStub(results: [.success(image)])
        )
        #expect(viewModel.map == .unavailable)

        try finishImport(changing: pokemon, to: "Unova")
        await waitUntil { viewModel.map == .loaded(image) }

        #expect(viewModel.map == .loaded(image))
    }

    @Test func theMapOfThePreviousRegionIsIgnored() async throws {
        // Empty images could be considered equal.
        let previous = try #require(UIImage(systemName: "map"))
        let current = try #require(UIImage(systemName: "star"))
        let loader = HeldMapLoader(held: previous, following: current)
        let pokemon = try makeSavedPokemon(region: "Kanto")
        let viewModel = PokemonDetailViewModel(pokemon: pokemon, mapLoader: loader)
        await waitUntil { await loader.isHolding }

        try finishImport(changing: pokemon, to: "Unova")
        await waitUntil { viewModel.map == .loaded(current) }
        await loader.release()
        try await Task.sleep(for: .milliseconds(50))

        #expect(viewModel.map == .loaded(current))
    }

    // MARK: Loader

    @Test func theLoaderKeepsTheMap() async throws {
        let url = try #require(URL(string: "https://maps.test/\(UUID().uuidString)"))
        let loader = makeLoader(status: 200, data: png)
        #expect(loader.cachedImage(for: url) == nil)

        let image = try await loader.image(for: url)

        #expect(loader.cachedImage(for: url) === image)
    }

    @Test func aSavedImageIsUsedWithoutConnectionEvenIfItExpired() async throws {
        let url = try #require(URL(string: "https://maps.test/\(UUID().uuidString)"))
        let session = makeSession(status: 503, data: Data())
        try save(png, expired: true, for: url, in: session)

        _ = try await ImageLoader(session: session).image(for: url)
    }

    @Test func aDownloadedImageIsSaved() async throws {
        let url = try #require(URL(string: "https://maps.test/\(UUID().uuidString)"))
        let session = makeSession(status: 200, data: png)

        _ = try await ImageLoader(session: session).image(for: url)

        #expect(session.configuration.urlCache?.cachedResponse(for: URLRequest(url: url))?.data == png)
    }

    @Test func aSavedAnswerWithoutAnImageIsDownloadedAgain() async throws {
        let url = try #require(URL(string: "https://maps.test/\(UUID().uuidString)"))
        let session = makeSession(status: 200, data: png)
        try save(Data("<html></html>".utf8), expired: false, for: url, in: session)

        _ = try await ImageLoader(session: session).image(for: url)
    }

    @Test(arguments: [404, 403, 200])
    func theLoaderRejectsAnswersWithoutAMap(status: Int) async throws {
        let url = try #require(URL(string: "https://maps.test/\(UUID().uuidString)"))
        let loader = makeLoader(status: status, data: Data("<html></html>".utf8))

        await #expect(throws: URLError.self) {
            try await loader.image(for: url)
        }
        #expect(loader.cachedImage(for: url) == nil)
    }

    // MARK: Helpers

    private func makeViewModel(region: String = "Unova", loader: MapLoaderStub) -> PokemonDetailViewModel {
        let pokemon = Pokemon(context: context)
        pokemon.region = region
        return PokemonDetailViewModel(pokemon: pokemon, mapLoader: loader)
    }

    /// Only a saved Pokémon can be refreshed after an import.
    private func makeSavedPokemon(region: String?) throws -> Pokemon {
        _ = try context.persistentStoreCoordinator?.addPersistentStore(
            ofType: NSInMemoryStoreType, configurationName: nil, at: nil
        )
        let pokemon = Pokemon(context: context)
        pokemon.region = region
        try context.save()
        return pokemon
    }

    private func finishImport(changing pokemon: Pokemon, to region: String) throws {
        pokemon.region = region
        try context.save()
        NotificationCenter.default.post(name: .pokemonDataImportDidFinish, object: nil)
    }

    private func waitUntil(_ condition: () async -> Bool) async {
        for _ in 0..<200 {
            if await condition() {
                return
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func waitUntilLoaded(_ viewModel: PokemonDetailViewModel) async {
        for _ in 0..<200 where viewModel.map == .loading {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private var png: Data {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData {
            $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }

    private func save(_ data: Data, expired: Bool, for url: URL, in session: URLSession) throws {
        let headers = ["Cache-Control": "max-age=\(expired ? 0 : 300)", "Date": "Mon, 01 Jan 2024 00:00:00 GMT"]
        let response = try #require(
            HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)
        )
        let cache = try #require(session.configuration.urlCache)
        cache.storeCachedResponse(CachedURLResponse(response: response, data: data), for: URLRequest(url: url))
    }

    private func makeLoader(status: Int, data: Data) -> ImageLoader {
        ImageLoader(session: makeSession(status: status, data: data))
    }

    private func makeSession(status: Int, data: Data) -> URLSession {
        ServerStub.answer = (status, data)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ServerStub.self]
        return URLSession(configuration: configuration)
    }
}

private actor MapResults {
    private var results: [Result<UIImage, Error>]

    init(_ results: [Result<UIImage, Error>]) {
        self.results = results
    }

    func next() throws -> UIImage {
        guard !results.isEmpty else {
            throw URLError(.unknown)
        }
        return try results.removeFirst().get()
    }
}

private struct MapLoaderStub: ImageLoading {
    private let cached: UIImage?
    private let results: MapResults

    init(results: [Result<UIImage, Error>] = [], cached: UIImage? = nil) {
        self.results = MapResults(results)
        self.cached = cached
    }

    func cachedImage(for url: URL) -> UIImage? {
        cached
    }

    func image(for url: URL) async throws -> UIImage {
        try await results.next()
    }
}

/// Holds the first map until it is released. The following ones load right away.
private actor HeldMapLoader: ImageLoading {
    private let held: UIImage
    private let following: UIImage
    private var wasRequested = false
    private var continuation: CheckedContinuation<Void, Never>?

    var isHolding: Bool {
        continuation != nil
    }

    init(held: UIImage, following: UIImage) {
        self.held = held
        self.following = following
    }

    nonisolated func cachedImage(for url: URL) -> UIImage? {
        nil
    }

    func image(for url: URL) async throws -> UIImage {
        guard !wasRequested else {
            return following
        }
        wasRequested = true
        await withCheckedContinuation { continuation = $0 }
        return held
    }

    func release() {
        continuation?.resume()
        continuation = nil
    }
}

private final class ServerStub: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var answer: (status: Int, data: Data) = (200, Data())

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(
                url: url, statusCode: Self.answer.status, httpVersion: nil, headerFields: nil
              ) else {
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.answer.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
