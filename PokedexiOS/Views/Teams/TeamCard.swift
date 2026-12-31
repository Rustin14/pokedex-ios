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
    let pokemon: ChampionsPokemon
    let member: TeamMember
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
        let color = pokemon.type.first?.color ?? .gray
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
            TeamStatistics(member: member, base: pokemon.base, inColumns: layout == .statisticsInColumns || layout == .narrowMargins)
                .padding(spacing)
                .background(.background.opacity(0.6), in: .rect(cornerRadius: 16))
        }
        .padding(layout == .narrowMargins ? 10 : 16)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(pokemon.name.localized())
                .font(.title2.bold())
                // Beside the artwork, a long name would be hyphenated.
                .lineLimit(isArtworkBelowName ? nil : 1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            PokemonTypesRow(types: pokemon.type)
                .font(.subheadline.weight(.medium))
        }
        // Room for the menu.
        .padding(.trailing, isArtworkBelowName ? 44 : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func artwork(minimumHeight: CGFloat) -> some View {
        PokemonArtwork(url: pokemon.image.artworkURL)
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
                if let ability = member.ability.map({ PokemonAbility(key: $0, isHidden: $0 == pokemon.hiddenAbility) }) {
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
    let onAdd: () -> Void

    var body: some View {
        Button(action: onAdd) {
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
            .contentShape(.rect(cornerRadius: 28))
        }
        .buttonStyle(.plain)
    }
}

/// A member that the current data doesn't have. It isn't deleted, because it was chosen by the user.
struct UnknownTeamCard: View {
    let member: TeamMember

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "questionmark.circle")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Pokémon not available")
                .font(.headline)
            Text("“\(member.pokemonID)” isn't in the data of this version. Change it or remove it.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background.secondary, in: .rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}

/// The "…" of a card.
struct TeamCardMenu: View {
    let name: String
    let onReplace: () -> Void
    /// `nil` if the Pokédex doesn't have it.
    let onShow: (() -> Void)?
    let onRemove: () -> Void

    var body: some View {
        Menu {
            Button("Change Pokémon", systemImage: "arrow.left.arrow.right", action: onReplace)
            if let onShow {
                Button("View in the Pokédex", systemImage: "square.grid.2x2", action: onShow)
            }
            Button("Remove from Team", systemImage: "trash", role: .destructive, action: onRemove)
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.semibold))
                // Like the buttons of the bars, it doesn't grow with the text.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .frame(width: 36, height: 36)
                .background(.background.opacity(0.6), in: .circle)
                // The touch target is larger than the circle.
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Options for \(name)")
    }
}

/// The six statistics at level 50, with bars or in two columns.
private struct TeamStatistics: View {
    let member: TeamMember
    let base: BasePoints
    let inColumns: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Level \(50)")
                .font(.caption)
                .foregroundStyle(.secondary)
            if inColumns {
                HStack(spacing: 24) {
                    column(PokemonStatistic.allCases.prefix(3))
                    column(PokemonStatistic.allCases.suffix(3))
                }
            } else {
                column(PokemonStatistic.allCases[...])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func column(_ statistics: ArraySlice<PokemonStatistic>) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
            ForEach(statistics, id: \.self) { statistic in
                row(statistic, value: member.value(of: statistic, base: base))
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
