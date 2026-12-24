//
//  RegionMapLoader.swift
//  PokedexiOS
//

import UIKit

protocol RegionMapLoading: Sendable {
    /// The map if it was already loaded since the app was opened.
    func cachedImage(for url: URL) -> UIImage?
    func image(for url: URL) async throws -> UIImage
}

struct RegionMapLoader: RegionMapLoading {
    private static let cache = NSCache<NSURL, UIImage>()
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func cachedImage(for url: URL) -> UIImage? {
        Self.cache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let image = cachedImage(for: url) {
            return image
        }

        let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 20))
        guard (response as? HTTPURLResponse)?.statusCode == 200, let image = UIImage(data: data) else {
            throw URLError(.badServerResponse)
        }

        // Decoded here, so that the main thread doesn't do it when the map is shown.
        let preparedImage = await image.byPreparingForDisplay() ?? image
        Self.cache.setObject(preparedImage, forKey: url as NSURL)
        return preparedImage
    }
}
