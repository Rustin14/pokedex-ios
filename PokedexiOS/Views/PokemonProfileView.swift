//
//  PokemonProfileView.swift
//  PokedexiOS
//

import SwiftUI

/// Measures and abilities of a Pokémon.
struct PokemonProfileView: View {
    @ObservedObject var pokemon: Pokemon

    @Binding var selectedAbility: PokemonAbility?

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
                    .accessibilityElement(children: .combine)
            }
            if let weight = pokemon.localizedWeight() {
                row("Weight") { Text(weight) }
                    .accessibilityElement(children: .combine)
            }

            let abilities = pokemon.localizedAbilities()
            if !abilities.isEmpty {
                row("Abilities") {
                    VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
                        ForEach(abilities, id: \.self) { ability in
                            abilityButton(ability)
                        }
                    }
                    .anchorPreference(key: SelectedAbilityKey.self, value: .bounds) { bounds in
                        selectedAbility.map { SelectedAbilityKey.Selection(ability: $0, listBounds: bounds) }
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
    }

    private func abilityButton(_ ability: PokemonAbility) -> some View {
        Button {
            let isSelected = selectedAbility == ability
            withAnimation(.snappy(duration: 0.2)) {
                selectedAbility = isSelected ? nil : ability
            }
            if !isSelected {
                AccessibilityNotification.Announcement(ability.description).post()
            }
        } label: {
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing) {
                Text(ability.name)
                if ability.isHidden {
                    Text("Hidden ability")
                        .font(.footnote)
                        .fontWeight(.regular)
                        // `.secondary` would be a lighter tint inside a button.
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
        }
        .accessibilityHint("Shows its description")
    }
}
