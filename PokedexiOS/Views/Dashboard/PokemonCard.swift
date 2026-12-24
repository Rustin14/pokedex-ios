//
//  PokemonCard.swift
//  PokedexiOS
//

import SwiftUI

/// A Pokémon in a shelf or in a grid.
struct PokemonCard: View {
    @ObservedObject var pokemon: Pokemon

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PokemonArtwork(pokemon: pokemon)
                .padding(12)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(.background.secondary, in: .rect(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 2) {
                Text(pokemon.localizedName())
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(verbatim: "#\(pokemon.id)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
