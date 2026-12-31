//
//  PokemonArtwork.swift
//  PokedexiOS
//

import Combine
import SwiftUI

extension Images {
    var artworkURL: URL? { URL(string: hiresURL ?? spriteURL ?? .empty) }
}

extension Pokemon {
    var artworkURL: URL? { images?.artworkURL }
}

extension ImageModel {
    var artworkURL: URL? { URL(string: hires ?? sprite) }
}

/// Artwork of a Pokémon or of one of its forms. A silhouette replaces it while it loads and when it can't be downloaded.
struct PokemonArtwork: View {
    private let url: URL?
    private let loader: ImageLoading = ImageLoader()
    private let retries: AnyPublisher<Void, Never> = ImageRetry.signals
    @State private var loadedImage: UIImage?

    init(url: URL?) {
        self.url = url
    }

    init(pokemon: Pokemon, form: PokemonForm? = nil) {
        // A form never borrows the artwork of its Pokémon.
        self.init(url: form.map { $0.images?.artworkURL } ?? pokemon.artworkURL)
    }

    var body: some View {
        ZStack {
            if let image = loadedImage ?? url.flatMap(loader.cachedImage) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .transition(.opacity)
            } else {
                Image(systemName: "circle.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.quaternary)
                    .scaleEffect(0.5)
            }
        }
        .accessibilityHidden(true)
        // An image that fails is retried after each signal, and also when the view reappears.
        .task(id: url) {
            loadedImage = url.flatMap(loader.cachedImage)
            guard loadedImage == nil, let url,
                  let image = await loader.image(for: url, retryingOn: retries) else {
                return
            }
            withAnimation(.easeOut(duration: 0.2)) {
                loadedImage = image
            }
        }
    }
}
