//
//  FeaturedPokemonView.swift
//  PokedexiOS
//

import SwiftUI

/// Pokémon of the day, with its main actions.
struct FeaturedPokemonView: View {
    @ObservedObject var pokemon: Pokemon
    let namespace: Namespace.ID
    let onToggleFavorite: () -> Void

    var body: some View {
        PokemonHeader(pokemon: pokemon, caption: Text("Pokémon of the Day")) {
            // Without a `GlassEffectContainer`, which hides the button from the zoom transition.
            HStack(spacing: 12) {
                PokemonLink(pokemon: pokemon, namespace: namespace) {
                    Text("View Details")
                        .padding(.horizontal, 8)
                }
                .glassButtonStyle(prominent: true)

                FavoriteButton(isFavorite: pokemon.isFavorite, action: onToggleFavorite)
                    .buttonBorderShape(.circle)
                    .glassButtonStyle()
            }
            .controlSize(.large)
        }
    }
}

struct FavoriteButton: View {
    let isFavorite: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(
                isFavorite ? "Remove from Favorites" : "Add to Favorites",
                systemImage: isFavorite ? "star.fill" : "star"
            )
            .labelStyle(.iconOnly)
            .contentTransition(.symbolEffect(.replace))
        }
        .sensoryFeedback(.selection, trigger: isFavorite)
    }
}
