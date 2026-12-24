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

/// Small overlapping symbols of the types, as a decorative preview of the grid.
struct PokemonTypeStack: View {
    let types: [PokemonGroup]
    private let iconSize: CGFloat = 24
    private let visibleWidth: CGFloat = 14

    var body: some View {
        HStack(spacing: 0) {
            ForEach(types) { group in
                if let type = PokemonTypeEnum(rawValue: group.id) {
                    Image(systemName: type.symbolName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: iconSize, height: iconSize)
                        .background(type.color, in: .circle)
                        .overlay(Circle().stroke(.background, lineWidth: 1.5))
                        // Narrower than the icon, so the next one overlaps it, and more so when there is little room.
                        .frame(minWidth: 0, maxWidth: visibleWidth, alignment: .leading)
                }
            }
        }
        .padding(.trailing, iconSize - visibleWidth)
        .accessibilityHidden(true)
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
