//
//  PokemonSearchView.swift
//  PokedexiOS
//

import SwiftUI

/// Search tab. Before typing, it offers the types to browse the Pokédex.
struct PokemonSearchView: View {
    @StateObject private var viewModel: PokedexListViewModel
    @State private var types: [PokemonGroup] = []

    init(viewModel: @autoclosure @escaping @MainActor () -> PokedexListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    private var isSearching: Bool {
        !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Search")
                .searchable(text: $viewModel.searchText, prompt: "Pokémon name")
        }
        .onAppear(perform: viewModel.fetchAllPokemons)
        .onReceive(viewModel.$state) { state in
            guard types.isEmpty, case .content(let pokemon) = state else {
                return
            }
            types = PokemonDashboard(pokemon: pokemon, date: .now)?.types ?? []
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .content(let pokemon):
            ScrollView {
                Group {
                    if isSearching {
                        PokemonGrid(pokemon: pokemon)
                    } else {
                        PokemonTypeGrid(types: types)
                    }
                }
                .scenePadding()
            }
        default:
            PokemonCollectionView(state: viewModel.state, onRetry: viewModel.retry) {
                ContentUnavailableView("No Pokémon available", systemImage: "rectangle.stack")
            }
        }
    }
}
