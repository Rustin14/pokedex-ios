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
        viewModel: @autoclosure @escaping () -> PokemonFavoritesViewModel = PokemonFavoritesViewModel()
    ) {
        self.usesParentNavigation = usesParentNavigation
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    @ViewBuilder
    private var favoriteContent: some View {
        if viewModel.filteredPokemon.isEmpty {
            ContentUnavailableView(
                "No favorite Pokémon",
                systemImage: "star.slash"
            )
        } else {
            List(viewModel.filteredPokemon) { pokemon in
                NavigationLink {
                    PokemonDetail(viewModel: PokemonDetailViewModel(pokemon: pokemon))
                } label: {
                    PokemonRow(pokemon: pokemon)
                }
            }
        }
    }

    private var favoriteList: some View {
        favoriteContent
            .onAppear {
                viewModel.fetchFavoritePokemon()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                VStack {
                    Text(viewModel.errorMessage ?? .empty)
                    
                    Button("OK", role: .cancel) {}
                }
            }
            .navigationTitle("Favoritos")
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
