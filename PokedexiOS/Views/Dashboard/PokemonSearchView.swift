//
//  PokemonSearchView.swift
//  PokedexiOS
//

import SwiftUI

/// Search tab. Before typing, it offers the types to browse the Pokédex.
struct PokemonSearchView: View {
    @StateObject private var viewModel: PokemonSearchViewModel

    init(viewModel: @autoclosure @escaping @MainActor () -> PokemonSearchViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Search")
                .searchable(text: $viewModel.searchText, prompt: "Pokémon name")
        }
        .onAppear(perform: viewModel.load)
        .readErrorAlert(isPresented: $viewModel.showReadError)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .types(let types):
            ScrollView {
                PokemonTypeGrid(types: types)
                    .scenePadding()
            }
        case .collection(let collection):
            PokemonCollectionView(state: collection, onRetry: viewModel.retry) {
                ContentUnavailableView("No Pokémon available", systemImage: "rectangle.stack")
            }
        }
    }
}
