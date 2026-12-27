//
//  ComparisonView.swift
//  PokedexiOS
//

import SwiftUI

/// Two Pokémon side by side. Their statistics, types, strengths and weaknesses are pages that slide together.
struct ComparisonView: View {
    private enum Side: Identifiable {
        case first
        case second

        var id: Self { self }
    }

    private enum Section: CaseIterable {
        case statistics
        case types
        case strengths
        case weaknesses

        var title: LocalizedStringKey {
            switch self {
            case .statistics: "Statistics"
            case .types: "Types"
            case .strengths: "Strengths"
            case .weaknesses: "Weaknesses"
            }
        }
    }

    let pokemon: [Pokemon]

    @State private var first: Pokemon?
    @State private var second: Pokemon?
    @State private var choosing: Side?
    /// Optional because `scrollPosition` needs it.
    @State private var section: Section? = .statistics
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Starts with the first two favorites, if there are any.
    init(pokemon: [Pokemon]) {
        self.pokemon = pokemon
        let favorites = pokemon.lazy.filter(\.isFavorite).prefix(2)
        _first = State(initialValue: favorites.first)
        _second = State(initialValue: favorites.dropFirst().first)
    }

    /// Side by side, or one below the other with large text, which needs the whole width.
    private func columns(spacing: CGFloat, @ViewBuilder content: () -> some View) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: spacing))
        return layout(content)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                columns(spacing: 12) {
                    selector(first, side: .first)
                    selector(second, side: .second)
                }
                if let first, let second {
                    sectionPicker
                    pages(first, second)
                } else {
                    Text("Choose two Pokémon to compare them.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 24)
                }
            }
            .frame(maxWidth: 720)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Compare")
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $choosing) { side in
            PokemonPicker(pokemon: pokemon) { chosen in
                switch side {
                case .first: first = chosen
                case .second: second = chosen
                }
            }
        }
    }

    // MARK: Selectors

    private func selector(_ pokemon: Pokemon?, side: Side) -> some View {
        let color = pokemon?.mainColor ?? .gray
        return Button {
            choosing = side
        } label: {
            VStack(spacing: 6) {
                if let pokemon {
                    PokemonArtwork(pokemon: pokemon)
                        .frame(height: 116)
                    HStack(spacing: 4) {
                        Text(pokemon.localizedName())
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: "#\(pokemon.id)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else {
                    Image(systemName: "plus.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .frame(height: 116)
                        .accessibilityHidden(true)
                    Text("Choose a Pokémon")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [color.opacity(0.35), color.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: .rect(cornerRadius: 20)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(pokemon == nil ? Text(verbatim: .empty) : Text("Changes the Pokémon"))
    }

    @ViewBuilder
    private var sectionPicker: some View {
        let picker = Picker("Section", selection: $section.animation()) {
            ForEach(Section.allCases, id: \.self) { section in
                Text(section.title).tag(Optional(section))
            }
        }
        // The text of a segmented control doesn't grow with Dynamic Type.
        if dynamicTypeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    // MARK: Pages

    private func pages(_ first: Pokemon, _ second: Pokemon) -> some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Section.allCases, id: \.self) { section in
                    page(section, first, second)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background.secondary, in: .rect(cornerRadius: 20))
                        .padding(.horizontal, 16)
                        .containerRelativeFrame(.horizontal)
                        // VoiceOver changes the page with the picker.
                        .accessibilityHidden(section != self.section)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $section)
        .scrollIndicators(.hidden)
        // The pages reach the edges of the screen while they slide.
        .padding(.horizontal, -16)
    }

    @ViewBuilder
    private func page(_ section: Section, _ first: Pokemon, _ second: Pokemon) -> some View {
        switch section {
        case .statistics:
            StatisticsComparison(first: first, second: second)
        case .types:
            VStack(alignment: .leading, spacing: 16) {
                pair(first, second) { pokemon, _ in
                    ForEach(pokemon.types, id: \.self) { type in
                        TypeRow(type: type)
                    }
                }
                Divider()
                Text("Damage to each other")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                pair(first, second) { pokemon, rival in
                    Text("Against \(rival.localizedName())")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ForEach(pokemon.types, id: \.self) { type in
                        TypeRow(type: type, multiplier: type.damageMultiplier(against: rival.types))
                    }
                }
            }
        case .strengths:
            VStack(alignment: .leading, spacing: 16) {
                explanation("Deals double damage to")
                pair(first, second) { pokemon, _ in
                    let strengths = PokemonTypeEnum.strengths(of: pokemon.types)
                    ForEach(strengths, id: \.self) { type in
                        TypeRow(type: type)
                    }
                    if strengths.isEmpty {
                        Text("None")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        case .weaknesses:
            VStack(alignment: .leading, spacing: 16) {
                explanation("Takes more damage from")
                pair(first, second) { pokemon, _ in
                    ForEach(PokemonTypeEnum.weaknesses(of: pokemon.types), id: \.multiplier) { matchup in
                        ForEach(matchup.types, id: \.self) { type in
                            TypeRow(type: type, multiplier: matchup.multiplier)
                        }
                    }
                }
            }
        }
    }

    private func explanation(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }

    /// The same content for each Pokémon, which also gets its rival.
    private func pair(
        _ first: Pokemon,
        _ second: Pokemon,
        @ViewBuilder content: @escaping (Pokemon, Pokemon) -> some View
    ) -> some View {
        columns(spacing: 24) {
            column(of: first) { content(first, second) }
            column(of: second) { content(second, first) }
        }
    }

    private func column(of pokemon: Pokemon, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Side by side, the position below its selector already tells whose it is.
            if dynamicTypeSize.isAccessibilitySize {
                Text(pokemon.localizedName())
                    .font(.headline)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(pokemon.localizedName()))
    }
}

/// A type with the damage it deals or takes, if it matters.
private struct TypeRow: View {
    let type: PokemonTypeEnum
    var multiplier: Double?
    @ScaledMetric(relativeTo: .subheadline) private var iconSize: CGFloat = 26

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: type.symbolName)
                .font(.caption)
                .foregroundStyle(.white)
                .frame(width: iconSize, height: iconSize)
                .background(type.color, in: .circle)
                .accessibilityHidden(true)
            Text(type.title)
                .font(.subheadline)
            Spacer(minLength: 0)
            if let multiplier {
                Text(verbatim: TypeMatchup.symbol(for: multiplier))
                    .font(.headline)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The base statistics of two Pokémon, with bars that grow from the center.
private struct StatisticsComparison: View {
    let first: Pokemon
    let second: Pokemon

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .footnote) private var titleWidth: CGFloat = 72

    var body: some View {
        let statistics = Array(zip(first.baseStatistics, second.baseStatistics))
        VStack(spacing: 18) {
            ForEach(statistics, id: \.0.id) { left, right in
                row(Text(left.shortTitle), spoken: Text(left.title), Int(left.value), Int(right.value), showsBars: true)
            }
            Divider()
            row(
                Text("Total"),
                spoken: Text("Total"),
                statistics.reduce(0) { $0 + Int($1.0.value) },
                statistics.reduce(0) { $0 + Int($1.1.value) },
                showsBars: false
            )
        }
    }

    private func row(_ title: Text, spoken: Text, _ left: Int, _ right: Int, showsBars: Bool) -> some View {
        VStack(spacing: 6) {
            if dynamicTypeSize.isAccessibilitySize {
                spoken
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                value(left, isHigher: left > right, alignment: .leading)
                bar(left, color: first.mainColor, isHigher: left >= right, alignment: .trailing)
                    .opacity(showsBars ? 1 : 0)
                if !dynamicTypeSize.isAccessibilitySize {
                    title
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .frame(width: titleWidth)
                }
                bar(right, color: second.mainColor, isHigher: right >= left, alignment: .leading)
                    .opacity(showsBars ? 1 : 0)
                value(right, isHigher: right > left, alignment: .trailing)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityValue(
            Text(verbatim: "\(first.localizedName()) \(left), \(second.localizedName()) \(right)")
        )
    }

    private func value(_ value: Int, isHigher: Bool, alignment: Alignment) -> some View {
        // The widest value keeps every bar aligned.
        Text(verbatim: "000")
            .fontWeight(.bold)
            .hidden()
            .overlay(alignment: alignment) {
                Text(verbatim: "\(value)")
                    .fontWeight(isHigher ? .bold : .regular)
                    .foregroundStyle(isHigher ? .primary : .secondary)
                    .fixedSize()
            }
            .font(.callout)
            .monospacedDigit()
    }

    private func bar(_ value: Int, color: Color, isHigher: Bool, alignment: Alignment) -> some View {
        // The highest base statistic of any Pokémon is 255.
        let progress = min(max(Double(value) / 255, 0), 1)
        return Capsule()
            .fill(.quaternary)
            .overlay {
                GeometryReader { geometry in
                    Capsule()
                        .fill(color.opacity(isHigher ? 1 : 0.4))
                        .frame(width: geometry.size.width * progress)
                        .frame(maxWidth: .infinity, alignment: alignment)
                }
            }
            .frame(height: 10)
    }
}

private extension PokemonDetailViewModel.Statistic {
    /// Fits between the two bars.
    var shortTitle: LocalizedStringResource {
        switch id {
        case "hp": "HP"
        case "special-attack": "Sp. Atk"
        case "special-defense": "Sp. Def"
        default: title
        }
    }
}

private extension Pokemon {
    var mainColor: Color {
        types.first?.color ?? .gray
    }
}
