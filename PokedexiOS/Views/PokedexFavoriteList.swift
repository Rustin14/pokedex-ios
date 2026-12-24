//
//  PokemonFavoriteList.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 13/11/25.
//

import SwiftUI

struct PokedexFavoriteList: View {
    @StateObject private var viewModel: PokemonFavoritesViewModel

    init(
        viewModel: @autoclosure @escaping @MainActor () -> PokemonFavoritesViewModel = PokemonFavoritesViewModel()
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            PokemonCollectionView(state: viewModel.state, onRetry: viewModel.fetchFavoritePokemon) {
                ContentUnavailableView(
                    "No favorite Pokémon",
                    systemImage: "star",
                    description: Text("Tap the star on a Pokémon to keep it here.")
                )
            }
            .onAppear {
                viewModel.fetchFavoritePokemon()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? .empty)
            }
            .navigationTitle("Favorites")
            .searchable(text: $viewModel.searchText, prompt: "Search")
        }
    }
}

#Preview {
    PokedexFavoriteList()
}
