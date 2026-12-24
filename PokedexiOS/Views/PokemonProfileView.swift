//
//  PokemonProfileView.swift
//  PokedexiOS
//

import SwiftUI

/// Measures and abilities of a Pokémon.
struct PokemonProfileView: View {
    @ObservedObject var pokemon: Pokemon

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let height = pokemon.localizedHeight() {
                row("Height") { Text(height) }
            }
            if let weight = pokemon.localizedWeight() {
                row("Weight") { Text(weight) }
            }

            let abilities = pokemon.localizedAbilities()
            if !abilities.isEmpty {
                row("Abilities") {
                    VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 8) {
                        ForEach(abilities, id: \.self) { ability in
                            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing) {
                                Text(ability.name)
                                if ability.isHidden {
                                    Text("Hidden ability")
                                        .font(.footnote)
                                        .fontWeight(.regular)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .font(.subheadline)
    }

    private func row(_ title: LocalizedStringKey, @ViewBuilder value: () -> some View) -> some View {
        rowLayout {
            Text(title)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            value()
                .fontWeight(.semibold)
        }
        .accessibilityElement(children: .combine)
    }
}
