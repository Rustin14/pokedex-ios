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
            LoadingView()
        case .failed:
            LoadFailureView(onRetry: onRetry)
        case .empty:
            emptyContent()
        case .noResults(let query):
            ContentUnavailableView.search(text: query)
        case .content(let pokemon):
            ScrollView {
                PokemonGrid(pokemon: pokemon)
                    .scenePadding()
            }
        }
    }
}
