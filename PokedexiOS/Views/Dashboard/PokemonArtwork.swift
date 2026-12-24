//
//  PokemonArtwork.swift
//  PokedexiOS
//

import SwiftUI

/// Artwork of a Pokémon. A silhouette replaces it while it loads and when there is no connection.
struct PokemonArtwork: View {
    let pokemon: Pokemon

    private var url: URL? {
        URL(string: pokemon.images?.hiresURL ?? pokemon.images?.spriteURL ?? .empty)
    }

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
            if let image = phase.image {
                image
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
    }
}
