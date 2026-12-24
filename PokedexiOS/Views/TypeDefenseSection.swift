//
//  TypeDefenseSection.swift
//  PokedexiOS
//

import SwiftUI

/// Weaknesses and resistances of a Pokémon or a regional form with these types.
struct TypeDefenseSection: View {
    let types: [PokemonTypeEnum]

    var body: some View {
        DetailSection(Text("Weaknesses and Resistances")) {
            VStack(alignment: .leading, spacing: 20) {
                Text("Damage taken because of its types, without counting abilities")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(PokemonTypeEnum.defenseMatchups(of: types), id: \.multiplier) { matchup in
                    TypeMatchupView(matchup: matchup)
                }
                Text("Damage is normal (×1) for the types not shown.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
