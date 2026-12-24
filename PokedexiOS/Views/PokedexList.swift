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

    var body: some View {
        NavigationStack {
            PokemonCollectionView(state: viewModel.state, onRetry: viewModel.retry) {
                ContentUnavailableView {
                    Label("No Pokémon available", systemImage: "rectangle.stack")
                } actions: {
                    Button("Import Again", action: viewModel.importAgain)
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                }
            }
            .onAppear {
                viewModel.fetchAllPokemons()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? .empty)
            }
            .navigationTitle("Pokédex")
            .searchable(text: $viewModel.searchText, prompt: "Search")
        }
    }
}

#Preview {
    PokedexList(viewModel: PokedexListViewModel(importer: PokemonImportService()))
}
