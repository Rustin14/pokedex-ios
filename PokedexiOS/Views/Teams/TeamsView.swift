//
//  TeamsView.swift
//  PokedexiOS
//

import SwiftUI

/// The teams, each one leading to its cards.
struct TeamsView: View {
    @StateObject private var pokedex: PokedexListViewModel

    init(pokedex: @autoclosure @escaping @MainActor () -> PokedexListViewModel) {
        _pokedex = StateObject(wrappedValue: pokedex())
    }

    var body: some View {
        NavigationStack {
            Group {
                switch pokedex.state {
                case .loading:
                    LoadingView()
                case .failed:
                    LoadFailureView(onRetry: pokedex.retry)
                case .empty, .noResults:
                    EmptyPokedexView(onImport: pokedex.importAgain)
                case .content(let pokemon):
                    list(of: [Team.sample(from: pokemon)])
                }
            }
            .navigationTitle("Teams")
            .navigationDestination(for: Team.self, destination: TeamView.init)
        }
        .onAppear(perform: pokedex.fetchAllPokemons)
        .readErrorAlert(isPresented: $pokedex.showError)
    }

    private func list(of teams: [Team]) -> some View {
        List(teams, id: \.self) { team in
            NavigationLink(value: team) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(LocalizedStringKey(team.name))
                        .font(.headline)
                    HStack(spacing: 8) {
                        ForEach(team.members) { pokemon in
                            PokemonArtwork(pokemon: pokemon)
                                .frame(maxWidth: 44, maxHeight: 44)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
