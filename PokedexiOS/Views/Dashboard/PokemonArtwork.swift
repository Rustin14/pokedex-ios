//
//  PokemonArtwork.swift
//  PokedexiOS
//

import Combine
import SwiftUI

/// Artwork of a Pokémon or of one of its regional forms. A silhouette replaces it while it loads and when it can't be downloaded.
struct PokemonArtwork: View {
    let pokemon: Pokemon
    var form: PokemonForm?
    var loader: ImageLoading = ImageLoader()
    var retries: AnyPublisher<Void, Never> = ImageRetry.signals
    @State private var loadedImage: UIImage?

    private var url: URL? {
        // A form never borrows the artwork of its Pokémon.
        let images = if let form { form.images } else { pokemon.images }
        return URL(string: images?.hiresURL ?? images?.spriteURL ?? .empty)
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
