//
//  TeamCard.swift
//  PokedexiOS
//

import SwiftUI

/// How a card uses its height, from the most spacious to the most compact.
enum TeamCardLayout: CaseIterable {
    case artworkBelowName
    case artworkBesideName
    case statisticsInColumns
    case narrowMargins
}

/// A member of a team: what it is, what it carries and its statistics.
struct TeamCard: View {
    @ObservedObject var pokemon: Pokemon
    /// `nil` if none fits, so the card scrolls vertically.
    let layout: TeamCardLayout?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var spacing: CGFloat { layout == .narrowMargins ? 6 : 12 }
    private var isArtworkBelowName: Bool { layout == nil || layout == .artworkBelowName }

    var body: some View {
        Group {
            if layout == nil {
                ScrollView {
                    content
                }
                .scrollBounceBehavior(.basedOnSize)
            } else {
                content
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(cardColor, in: .rect(cornerRadius: 28))
        .clipShape(.rect(cornerRadius: 28))
        .accessibilityElement(children: .contain)
    }

    private var cardColor: LinearGradient {
        let color = pokemon.types.first?.color ?? .gray
        return LinearGradient(colors: [color.opacity(0.4), color.opacity(0.15)], startPoint: .top, endPoint: .bottom)
    }

    private var content: some View {
        VStack(spacing: spacing) {
            if isArtworkBelowName {
                identity
                artwork(minimumHeight: 150)
            } else {
                HStack(spacing: 12) {
                    identity
                    artwork(minimumHeight: 76)
                }
            }
            slots
            TeamStatistics(pokemon: pokemon, inColumns: layout == .statisticsInColumns || layout == .narrowMargins)
                .padding(spacing)
                .background(.background.opacity(0.6), in: .rect(cornerRadius: 16))
        }
        .padding(layout == .narrowMargins ? 10 : 16)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(pokemon.localizedName())
                .font(.title2.bold())
                // Beside the artwork, a long name would be hyphenated.
                .lineLimit(isArtworkBelowName ? nil : 1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            PokemonTypesRow(types: pokemon.types)
                .font(.subheadline.weight(.medium))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func artwork(minimumHeight: CGFloat) -> some View {
        PokemonArtwork(pokemon: pokemon)
            .frame(maxWidth: .infinity)
            .frame(minHeight: minimumHeight, idealHeight: minimumHeight, maxHeight: .infinity)
    }

    // MARK: Slots

    /// Side by side, or one below the other with large text.
    private func pair(@ViewBuilder content: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout(content)
    }

    private var slots: some View {
        VStack(spacing: 8) {
            pair {
                if let ability = pokemon.localizedAbilities().last {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Ability")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(ability.name)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(layout == nil ? nil : 1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 12)
                    .slotFrame(alignment: .leading)
                    .background(.background.opacity(0.6), in: .rect(cornerRadius: 14))
                    .accessibilityElement(children: .combine)
                }
                EmptySlot(title: "Item")
                    .accessibilityElement()
                    .accessibilityLabel("Item")
                    .accessibilityValue("Empty")
            }
            ForEach(0..<2, id: \.self) { row in
                pair {
                    EmptySlot(title: "Move")
                    EmptySlot(title: "Move")
                }
                // One element, because four equal ones say nothing more.
                .accessibilityElement()
                .accessibilityLabel("Moves")
                .accessibilityValue("Empty")
                .accessibilityHidden(row > 0)
            }
        }
    }
}

/// Place for something that can't be chosen yet, so it isn't a button.
private struct EmptySlot: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "plus")
            Text(title)
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .slotFrame(alignment: .center)
        .dashedBorder(cornerRadius: 14)
    }
}

/// The last card of an incomplete team.
struct EmptyTeamCard: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "plus.circle")
                .font(.largeTitle)
                .accessibilityHidden(true)
            Text("Add Pokémon")
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dashedBorder(cornerRadius: 28)
        .accessibilityElement()
        .accessibilityLabel("Add Pokémon")
        .accessibilityValue("Empty")
    }
}

/// The six statistics at level 50, with bars or in two columns.
private struct TeamStatistics: View {
    @ObservedObject var pokemon: Pokemon
    let inColumns: Bool

    private let build = StatisticsBuild()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let baseStats = pokemon.baseStats {
            VStack(alignment: .leading, spacing: 6) {
                Text("Level \(build.level)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if inColumns {
                    HStack(spacing: 24) {
                        column(PokemonStatistic.allCases.prefix(3), baseStats)
                        column(PokemonStatistic.allCases.suffix(3), baseStats)
                    }
                } else {
                    column(PokemonStatistic.allCases[...], baseStats)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func column(_ statistics: ArraySlice<PokemonStatistic>, _ baseStats: BaseStats) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
            ForEach(statistics, id: \.self) { statistic in
                row(statistic, value: build.value(of: statistic, base: baseStats.value(of: statistic)))
            }
        }
        .font(.footnote)
    }

    private func row(_ statistic: PokemonStatistic, value: Int) -> some View {
        let showsBar = !inColumns && !dynamicTypeSize.isAccessibilitySize
        return GridRow {
            // In columns, large names need its room.
            if !inColumns || dynamicTypeSize <= .xLarge {
                Image(systemName: statistic.symbolName)
                    .font(.caption2)
                    .foregroundStyle(statistic.color)
                    .gridColumnAlignment(.center)
                    .accessibilityHidden(true)
            }
            Text(statistic.shortTitle)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: showsBar ? nil : .infinity, alignment: .leading)
                // Speaks for the whole row, because a modifier on `GridRow` applies to each cell.
                .accessibilityLabel(Text(statistic.title))
                .accessibilityValue(Text(value, format: .number))
            if showsBar {
                // Few Pokémon go over 200 at this level.
                Capsule()
                    .fill(.quaternary)
                    .overlay {
                        GeometryReader { geometry in
                            Capsule()
                                .fill(statistic.color)
                                .frame(width: geometry.size.width * min(Double(value) / 200, 1))
                        }
                    }
                    .frame(height: 8)
            }
            Text(value, format: .number)
                .fontWeight(.semibold)
                .monospacedDigit()
                .fixedSize()
                .gridColumnAlignment(.trailing)
                .accessibilityHidden(true)
        }
    }
}

/// Grows a little with the card, and leaves the rest of the room to the artwork.
private struct SlotFrame: ViewModifier {
    let alignment: Alignment
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .padding(.vertical, 4)
            .frame(minHeight: 44)
            // Never smaller than its text.
            .fixedSize(horizontal: false, vertical: true)
            .frame(
                maxWidth: .infinity,
                maxHeight: dynamicTypeSize.isAccessibilitySize ? .infinity : 64,
                alignment: alignment
            )
    }
}

private extension View {
    func slotFrame(alignment: Alignment) -> some View {
        modifier(SlotFrame(alignment: alignment))
    }

    func dashedBorder(cornerRadius: CGFloat) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
        }
    }
}
