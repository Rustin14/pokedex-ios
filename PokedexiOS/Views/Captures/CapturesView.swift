//
//  CapturesView.swift
//  PokedexiOS
//

import SwiftUI

/// The games, each one leading to the record of the Pokémon caught in it.
struct CapturesView: View {
    let importer: PokemonImporting

    var body: some View {
        NavigationStack {
            List(PokemonGame.allCases, id: \.self) { game in
                NavigationLink(value: game) {
                    HStack(spacing: 12) {
                        GameIcon(game: game)
                        Text(LocalizedStringKey(game.rawValue))
                    }
                    // Otherwise each one starts at the initials of its icon.
                    .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                }
            }
            .navigationTitle("Captures")
            .navigationDestination(for: PokemonGame.self) { game in
                GameCapturesView(
                    captures: GameCapturesViewModel(game: game),
                    pokedex: PokedexListViewModel(importer: importer, filter: PokedexFilter(game: game))
                )
            }
        }
    }
}

#Preview {
    CapturesView(importer: PokemonImportService())
}
