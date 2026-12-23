//
//  PokemonFavoriteList.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 13/11/25.
//

import SwiftUI

struct PokedexFavoriteList: View {
    @StateObject private var viewModel: PokemonFavoritesViewModel
    private let usesParentNavigation: Bool

    init(
        usesParentNavigation: Bool = false,
        viewModel: @autoclosure @escaping @MainActor () -> PokemonFavoritesViewModel = PokemonFavoritesViewModel()
    ) {
        self.usesParentNavigation = usesParentNavigation
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    private var favoriteContent: some View {
        PokemonCollectionView(state: viewModel.state, onRetry: viewModel.fetchFavoritePokemon) {
            ContentUnavailableView(
                "No favorite Pokémon",
                systemImage: "star.slash"
            )
        }
    }

    private var favoriteList: some View {
        favoriteContent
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

    @available(iOS 26.0, *)
    var glassPokemonList: some View {
        NavigationSplitView {
            favoriteList
        } detail: {
            Text("Select a Pokemon")
        }
    }
    
    var pokemonList: some View {
        NavigationSplitView {
            favoriteList
        } detail: {
            Text("Select a Pokemon")
        }
    }
    
    var body: some View {
        if usesParentNavigation {
            favoriteList
        } else {
            if #available(iOS 26.0, *) {
                glassPokemonList
            } else {
                pokemonList
            }
        }
    }
}

#Preview {
    PokedexFavoriteList()
}
