//
//  PokedexList.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexList: View {
    @StateObject var viewModel: PokedexListViewModel = PokedexListViewModel()

    @ViewBuilder
    private var pokedexContent: some View {
        if viewModel.filteredPokemon.isEmpty {
            ContentUnavailableView(
                "No Pokémon available",
                systemImage: "rectangle.stack"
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

    @available(iOS 26.0, *)
    var glassPokemonList: some View {
        NavigationSplitView {
            pokedexContent
            .onAppear {
                viewModel.fetchAllPokemons()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                VStack {
                    Text(viewModel.errorMessage ?? .empty)
                    
                    Button("OK", role: .cancel) {}
                }
            }
            .navigationTitle("Pokedex")
            .searchable(text: $viewModel.searchText, prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PokedexFavoriteList(usesParentNavigation: true)
                    } label: {
                        Image(systemName: "star")
                    }
                    .accessibilityLabel("Favorite Pokémon")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
                    } label: {
                        Image(systemName: "gear.circle")
                    }
                }
            }
        } detail: {
            Text("Select a Pokemon")
        }
    }
    
    var pokemonList: some View {
        NavigationSplitView {
            pokedexContent
            .onAppear {
                viewModel.fetchAllPokemons()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                VStack {
                    Text(viewModel.errorMessage ?? .empty)
                    
                    Button("OK", role: .cancel) {}
                }
            }
            .navigationTitle("Pokedex")
            .searchable(text: $viewModel.searchText, prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PokedexFavoriteList(usesParentNavigation: true)
                    } label: {
                        Image(systemName: "star")
                    }
                    .accessibilityLabel("Favorite Pokémon")
                }
            }
        } detail: {
            Text("Select a Pokemon")
        }
    }
    
    var body: some View {
        if #available(iOS 26.0, *) {
            glassPokemonList
        } else {
            pokemonList
        }
    }
}

#Preview {
    PokedexList()
}
