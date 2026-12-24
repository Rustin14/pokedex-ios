//
//  PokemonArtwork.swift
//  PokedexiOS
//

import SwiftUI

/// Artwork of a Pokémon. A silhouette replaces it while it loads and when it can't be downloaded.
struct PokemonArtwork: View {
    let pokemon: Pokemon
    var loader: ImageLoading = ImageLoader()
    @State private var loadedImage: UIImage?

    private var url: URL? {
        URL(string: pokemon.images?.hiresURL ?? pokemon.images?.spriteURL ?? .empty)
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
        // Runs again when the view reappears, which retries the images that failed.
        .task(id: url) {
            loadedImage = url.flatMap(loader.cachedImage)
            guard loadedImage == nil, let url, let image = try? await loader.image(for: url) else {
                return
            }
            withAnimation(.easeOut(duration: 0.2)) {
                loadedImage = image
            }
        }
    }
}
