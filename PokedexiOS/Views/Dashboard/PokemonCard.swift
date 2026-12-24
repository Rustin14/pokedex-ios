//
//  PokemonCard.swift
//  PokedexiOS
//

import SwiftUI

/// A Pokémon in a shelf or in a grid.
struct PokemonCard: View {
    @ObservedObject var pokemon: Pokemon
    var form: PokemonForm?
    /// Its number in the Pokédex of a game, if it isn't the national one.
    var number: Int16?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PokemonArtwork(pokemon: pokemon, form: form)
                .padding(12)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(.background.secondary, in: .rect(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 2) {
                Text(form?.localizedName() ?? pokemon.localizedName())
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    // The names of the forms are longer, and the region goes at the end in Spanish.
                    .lineLimit(form == nil ? 1 : 2)
                Text(verbatim: "#\(number ?? pokemon.id)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
