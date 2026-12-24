//
//  ImageRetry.swift
//  PokedexiOS
//

import Combine
import Network
import UIKit

/// Tells when it is worth trying again to download the images that failed.
enum ImageRetry {
    /// Sent when the connection returns and when the app comes back to the foreground.
    static let signals: AnyPublisher<Void, Never> = ConnectionMonitor.shared.isConnected
        .connectionReturns()
        .merge(
            with: NotificationCenter.default
                .publisher(for: UIApplication.willEnterForegroundNotification)
                .map { _ in }
        )
        .eraseToAnyPublisher()
}

extension Publisher where Output == Bool, Failure == Never {
    /// Ignores the first value, which is the connection there was when subscribing.
    func connectionReturns() -> AnyPublisher<Void, Never> {
        removeDuplicates()
            .dropFirst()
            .filter { $0 }
            .map { _ in }
            .eraseToAnyPublisher()
    }
}

extension ImageLoading {
    /// Tries again after each signal until the image loads. It is only `nil` if the task is cancelled.
    func image(for url: URL, retryingOn retries: AnyPublisher<Void, Never>) async -> UIImage? {
        // Listening starts before the first attempt, so a signal sent during a download isn't lost.
        let (signals, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let subscription = retries.sink { continuation.yield() }
        defer { subscription.cancel() }

        var iterator = signals.makeAsyncIterator()
        repeat {
            if let image = try? await image(for: url) {
                return image
            }
        } while await iterator.next() != nil
        return nil
    }
}

private final class ConnectionMonitor {
    static let shared = ConnectionMonitor()

    /// A connection is assumed until the system says otherwise.
    let isConnected = CurrentValueSubject<Bool, Never>(true)
    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { [isConnected] path in
            isConnected.send(path.status == .satisfied)
        }
        monitor.start(queue: .main)
    }
}
