//
//  PokedexList.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexList: View {
    @StateObject private var viewModel: PokedexListViewModel

    init(viewModel: @autoclosure @escaping @MainActor () -> PokedexListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    private var pokedexContent: some View {
        PokemonCollectionView(state: viewModel.state, onRetry: viewModel.retry) {
            ContentUnavailableView {
                Label("No Pokémon available", systemImage: "rectangle.stack")
            } actions: {
                Button("Import Again", action: viewModel.importAgain)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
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
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? .empty)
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
                        PokedexConfiguration(
                            configurationViewModel: PokedexConfigurationViewModel(),
                            usesParentNavigation: true
                        )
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
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? .empty)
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
    PokedexList(viewModel: PokedexListViewModel(importer: PokemonImportService()))
}
