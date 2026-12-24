//
//  ImageLoader.swift
//  PokedexiOS
//

import UIKit

protocol ImageLoading: Sendable {
    /// The image if it was already loaded since the app was opened.
    func cachedImage(for url: URL) -> UIImage?
    func image(for url: URL) async throws -> UIImage
}

/// Downloads images and keeps them on the device, so those already seen don't need a connection.
struct ImageLoader: ImageLoading {
    private static let memoryCache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 100 * 1024 * 1024
        return cache
    }()

    /// The artwork of the whole Pokédex takes about 130 MB. The system can delete it if it needs the space.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 0,
            diskCapacity: 200 * 1024 * 1024,
            directory: .cachesDirectory.appending(path: "Images")
        )
        return URLSession(configuration: configuration)
    }()

    private let session: URLSession

    init(session: URLSession? = nil) {
        self.session = session ?? Self.session
    }

    func cachedImage(for url: URL) -> UIImage? {
        Self.memoryCache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let image = cachedImage(for: url) {
            return image
        }

        // shortcut: a saved image is used even if it expired and is never renewed, change its URL to replace it.
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        let diskCache = session.configuration.urlCache
        if let saved = diskCache?.cachedResponse(for: request), let image = UIImage(data: saved.data) {
            return await prepare(image, for: url)
        }

        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, let image = UIImage(data: data) else {
            throw URLError(.badServerResponse)
        }
        diskCache?.storeCachedResponse(CachedURLResponse(response: response, data: data), for: request)
        return await prepare(image, for: url)
    }

    /// Decodes the image here, so that the main thread doesn't do it when it is shown.
    private func prepare(_ image: UIImage, for url: URL) async -> UIImage {
        let image = await image.byPreparingForDisplay() ?? image
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
        Self.memoryCache.setObject(image, forKey: url as NSURL, cost: cost)
        return image
    }
}
