//
//  PokemonTypeGrid.swift
//  PokedexiOS
//

import SwiftUI

/// All the types, as an entry point to their Pokémon.
struct PokemonTypeGrid: View {
    let types: [PokemonGroup]
    @ScaledMetric(relativeTo: .body) private var minimumWidth: CGFloat = 156

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 12)], spacing: 12) {
            ForEach(types) { group in
                if let type = PokemonTypeEnum(rawValue: group.id) {
                    NavigationLink {
                        PokemonGridScreen(group: group)
                    } label: {
                        row(for: type, count: group.pokemon.count)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func row(for type: PokemonTypeEnum, count: Int) -> some View {
        PokemonTypeLabel(type: type, count: count)
            .padding(12)
            .background(.background.secondary, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(type.title))
            .accessibilityValue("\(count) Pokémon")
    }
}

/// Symbol and name of a type, and optionally how many Pokémon have it.
struct PokemonTypeLabel: View {
    let type: PokemonTypeEnum
    var count: Int?
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 32

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(type.color)
                .frame(width: iconSize, height: iconSize)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(type.title)
                    .font(.body.weight(.medium))
                if let count {
                    Text(count, format: .number)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
