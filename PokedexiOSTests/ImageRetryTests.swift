//
//  ImageRetryTests.swift
//  PokedexiOSTests
//

import Combine
import Testing
import UIKit
@testable import PokedexiOS

@MainActor
struct ImageRetryTests {
    private let center = NotificationCenter()
    private let url = URL(filePath: "/image.png")

    private var retries: AnyPublisher<Void, Never> {
        center.publisher(for: .retry).map { _ in }.eraseToAnyPublisher()
    }

    // MARK: Images

    @Test(.timeLimit(.minutes(1)))
    func aFailedImageIsRetriedAfterEachSignal() async {
        let image = UIImage()
        let loader = LoaderStub(
            results: [.failure(URLError(.notConnectedToInternet)), .failure(URLError(.timedOut)), .success(image)]
        )
        let download = Task { await loader.image(for: url, retryingOn: retries) }

        await waitForAttempts(1, of: loader)
        center.post(name: .retry, object: nil)
        await waitForAttempts(2, of: loader)
        center.post(name: .retry, object: nil)

        #expect(await download.value === image)
        #expect(await loader.attempts == 3)
    }

    @Test(.timeLimit(.minutes(1)))
    func aSignalDuringAFailedDownloadIsNotLost() async {
        let image = UIImage()
        let loader = LoaderStub(
            results: [.failure(URLError(.networkConnectionLost)), .success(image)],
            signalsDuringFirstAttempt: center
        )

        #expect(await loader.image(for: url, retryingOn: retries) === image)
    }

    @Test(.timeLimit(.minutes(1)))
    func cancellingStopsTheRetries() async {
        let loader = LoaderStub(results: [.failure(URLError(.notConnectedToInternet)), .success(UIImage())])
        let download = Task { await loader.image(for: url, retryingOn: retries) }
        await waitForAttempts(1, of: loader)

        download.cancel()

        #expect(await download.value == nil)
        #expect(await loader.attempts == 1)
    }

    // MARK: Connection

    @Test(arguments: [
        ([true, true], 0),
        ([true, false], 0),
        ([false, true], 1),
        ([true, false, false, true, true], 1),
        ([true, false, true, false, true], 2)
    ])
    func onlyARecoveredConnectionIsASignal(connection: [Bool], expected: Int) {
        var signals = 0
        let subscription = connection.publisher.connectionReturns().sink { signals += 1 }

        #expect(signals == expected)
        subscription.cancel()
    }

    // MARK: Helpers

    private func waitForAttempts(_ count: Int, of loader: LoaderStub) async {
        while await loader.attempts < count, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }
}

private extension Notification.Name {
    static let retry = Notification.Name("retry")
}

private actor LoaderStub: ImageLoading {
    private(set) var attempts = 0
    private var results: [Result<UIImage, Error>]
    private let center: NotificationCenter?

    init(results: [Result<UIImage, Error>], signalsDuringFirstAttempt center: NotificationCenter? = nil) {
        self.results = results
        self.center = center
    }

    nonisolated func cachedImage(for url: URL) -> UIImage? {
        nil
    }

    func image(for url: URL) async throws -> UIImage {
        attempts += 1
        if attempts == 1 {
            center?.post(name: .retry, object: nil)
        }
        guard !results.isEmpty else {
            throw URLError(.unknown)
        }
        return try results.removeFirst().get()
    }
}
