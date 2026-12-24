//
//  EvolutionLineView.swift
//  PokedexiOS
//

import SwiftUI

/// The Pokémon of an evolution line, indented by stage. All but the current one open their detail.
struct EvolutionLineView: View {
    let stages: [EvolutionStage]
    let current: Pokemon

    @Namespace private var transition

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(stages) { stage in
                if stage.pokemon == current {
                    EvolutionRow(pokemon: stage.pokemon, stage: stage, isCurrent: true)
                } else {
                    PokemonLink(pokemon: stage.pokemon, namespace: transition) {
                        EvolutionRow(pokemon: stage.pokemon, stage: stage, isCurrent: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct EvolutionRow: View {
    @ObservedObject var pokemon: Pokemon
    let stage: EvolutionStage
    let isCurrent: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With the largest texts the names need its space, so only the indentation is left.
    private var showsArrow: Bool {
        stage.depth > 0 && !dynamicTypeSize.isAccessibilitySize
    }

    private var method: String? {
        stage.method.map { EvolutionMethod.localized($0) }
    }

    var body: some View {
        HStack(spacing: 12) {
            if showsArrow {
                Image(systemName: "arrow.turn.down.right")
                    .foregroundStyle(.secondary)
            }

            PokemonArtwork(pokemon: pokemon)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Text(pokemon.localizedName())
                    .font(.body.weight(isCurrent ? .bold : .medium))
                if let method {
                    Text(method)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if !isCurrent {
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.leading, CGFloat(showsArrow ? stage.depth - 1 : stage.depth) * 28)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isCurrent ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear))
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    /// The indentation can't be heard, so the label says which Pokémon it evolves from.
    private var label: Text {
        guard let previous = stage.previous, let method else {
            return Text(pokemon.localizedName())
        }
        return Text("\(pokemon.localizedName()) evolves from \(previous.localizedName()). \(method)")
    }
}
