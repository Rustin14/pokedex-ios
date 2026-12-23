//
//  PokemonCollectionView.swift
//  PokedexiOS
//

import SwiftUI

/// Shows a Pokémon collection in any of its states.
struct PokemonCollectionView<EmptyContent: View>: View {
    let state: PokemonCollectionState
    let onRetry: () -> Void
    @ViewBuilder let emptyContent: () -> EmptyContent

    var body: some View {
        switch state {
        case .loading:
            ProgressView("Loading Pokémon…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load Pokémon", systemImage: "exclamationmark.triangle")
            } description: {
                Text("Something went wrong. Please try again.")
            } actions: {
                Button("Retry", action: onRetry)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
        case .empty:
            emptyContent()
        case .noResults(let query):
            ContentUnavailableView.search(text: query)
        case .content(let pokemon):
            List(pokemon) { pokemon in
                NavigationLink {
                    PokemonDetail(viewModel: PokemonDetailViewModel(pokemon: pokemon))
                } label: {
                    PokemonRow(pokemon: pokemon)
                }
            }
        }
    }
}
