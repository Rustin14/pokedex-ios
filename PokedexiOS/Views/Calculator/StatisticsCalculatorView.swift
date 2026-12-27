//
//  StatisticsCalculatorView.swift
//  PokedexiOS
//

import SwiftUI

/// Final statistics of a Pokémon with a level, a nature, IVs and EVs.
struct StatisticsCalculatorView: View {
    @StateObject private var viewModel: StatisticsCalculatorViewModel
    @State private var isTypingLevel = false
    @State private var typedLevel = String.empty

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(pokemon: Pokemon) {
        _viewModel = StateObject(wrappedValue: StatisticsCalculatorViewModel(pokemon: pokemon))
    }

    private var pokemon: Pokemon { viewModel.pokemon }
    private var build: StatisticsBuild { viewModel.build }
    private var selection: PokemonStatistic { viewModel.selection }

    private var layout: AnyLayout {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(spacing: 12))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                pokemonCard
                natureMenu
                if let baseStats = pokemon.baseStats {
                    layout {
                        VStack(spacing: 12) {
                            statisticPicker
                            sliders
                        }
                        StatisticsHexagon(
                            build: build,
                            baseStats: baseStats,
                            color: pokemon.types.first?.color ?? .accentColor,
                            selection: $viewModel.selection
                        )
                        .calculatorCard()
                    }
                } else {
                    ContentUnavailableView("No base statistics available", systemImage: "chart.bar")
                }
            }
            .scenePadding(.horizontal)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .navigationTitle("Calculator")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $viewModel.isChoosingPokemon) {
            PokemonPicker(pokemon: viewModel.pokedex) { viewModel.pokemon = $0 }
        }
        .readErrorAlert(isPresented: $viewModel.showReadError)
        .alert("Level", isPresented: $isTypingLevel) {
            TextField("Level", text: $typedLevel)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("OK") {
                if let level = Int(typedLevel) {
                    viewModel.build.setLevel(level)
                }
            }
        } message: {
            Text("From 1 to 100")
        }
    }

    // MARK: Pokémon and level
    private var pokemonCard: some View {
        let layout = dynamicTypeSize > .xLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button(action: viewModel.choosePokemon) {
                HStack(spacing: 12) {
                    PokemonArtwork(pokemon: pokemon)
                        .frame(width: 72, height: 72)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(pokemon.localizedName())
                                .font(.title3.bold())
                                .multilineTextAlignment(.leading)
                            MenuIndicator()
                        }
                        PokemonTypesRow(types: pokemon.types)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Chooses another Pokémon")
            levelMenu
        }
        .calculatorCard(padding: 10)
    }

    private var levelMenu: some View {
        Menu {
            ForEach([50, 100], id: \.self) { level in
                Button("Level \(level)") { viewModel.build.setLevel(level) }
            }
            Button("Other Level…") {
                typedLevel = .empty
                isTypingLevel = true
            }
        } label: {
            HStack(spacing: 5) {
                Text("Lv. \(build.level)")
                    .monospacedDigit()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(.tint.opacity(0.14), in: .capsule)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .fixedSize()
        .accessibilityLabel(Text("Level \(build.level)"))
    }

    // MARK: Nature
    private var natureMenu: some View {
        let name = Text(LocalizedStringKey(build.nature.rawValue))
        return Menu {
            ForEach(PokemonNature.Statistic.allCases, id: \.self) { statistic in
                Section {
                    natureOptions(raising: statistic)
                } header: {
                    Text("Raises \(Text(statistic.title))")
                }
            }
            Section("Neutral") {
                natureOptions(raising: nil)
            }
        } label: {
            HStack(spacing: 8) {
                // The effect needs the room more than the title.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        natureTitle
                        Spacer(minLength: 8)
                        natureEffect
                        name.fontWeight(.semibold)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            natureTitle
                            Spacer(minLength: 8)
                            name.fontWeight(.semibold)
                        }
                        natureEffect
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        natureTitle
                        name.fontWeight(.semibold)
                        natureEffect
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                MenuIndicator()
            }
            .font(.subheadline)
            .frame(minHeight: 22)
            .calculatorCard(padding: 12)
            .contentShape(.rect)
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Nature")
        .accessibilityValue(spokenNature)
    }

    private var natureTitle: some View {
        Text("Nature")
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var natureEffect: some View {
        if let effect = build.nature.effect {
            HStack(spacing: 10) {
                natureChange(effect.raised, symbol: "arrow.up", color: effect.raised.color)
                natureChange(effect.lowered, symbol: "arrow.down", color: .secondary)
            }
            .font(.caption)
        }
    }

    private func natureChange(_ statistic: PokemonNature.Statistic, symbol: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .fontWeight(.bold)
                .foregroundStyle(color)
            Text(statistic.shortTitle)
                .foregroundStyle(.secondary)
        }
    }

    private var spokenNature: Text {
        let name = Text(LocalizedStringKey(build.nature.rawValue))
        guard let effect = build.nature.effect else {
            return name
        }
        let raised = Text("Raises \(Text(effect.raised.title))")
        let lowered = Text("Lowers \(Text(effect.lowered.title))")
        return name + Text(verbatim: ", ") + raised + Text(verbatim: ", ") + lowered
    }

    private func natureOptions(raising statistic: PokemonNature.Statistic?) -> some View {
        ForEach(PokemonNature.natures(raising: statistic), id: \.self) { nature in
            Toggle(isOn: Binding(get: { build.nature == nature }, set: { _ in viewModel.build.nature = nature })) {
                Text(LocalizedStringKey(nature.rawValue))
                if let lowered = nature.effect?.lowered {
                    Text("Lowers \(Text(lowered.title))")
                }
            }
        }
    }

    // MARK: Statistic, IVs and EVs
    @ViewBuilder
    private var statisticPicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Statistic", selection: $viewModel.selection) {
                ForEach(PokemonStatistic.allCases, id: \.self) { statistic in
                    Text(statistic.title)
                }
            }
            .pickerStyle(.menu)
        } else {
            let columns = dynamicTypeSize > .xLarge ? 3 : 6
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                ForEach(PokemonStatistic.allCases, id: \.self, content: statisticButton)
            }
        }
    }

    private func statisticButton(_ statistic: PokemonStatistic) -> some View {
        let isSelected = statistic == selection
        return Button {
            viewModel.selection = statistic
        } label: {
            VStack(spacing: 3) {
                Image(systemName: statistic.symbolName)
                    .font(.body)
                    .frame(minHeight: 24)
                    .foregroundStyle(isSelected ? .white : statistic.color)
                Text(statistic.shortTitle)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(isSelected ? .white : .primary)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                isSelected ? AnyShapeStyle(statistic.selectedColor) : AnyShapeStyle(.background.secondary),
                in: .rect(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(statistic.title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("statistic-\(statistic.rawValue)")
    }

    private var sliders: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    selectedTitle
                    Spacer(minLength: 8)
                    remainingEVs
                }
                VStack(alignment: .leading, spacing: 4) {
                    selectedTitle
                    remainingEVs
                }
            }
            .padding(.bottom, 6)
            StatisticSlider(
                title: "IV",
                value: Binding(get: { build.iv(of: selection) }, set: { viewModel.build.setIV($0, of: selection) }),
                maximum: StatisticsBuild.maximumIV,
                step: 1,
                color: selection.color
            )
            StatisticSlider(
                title: "EV",
                value: Binding(get: { build.ev(of: selection) }, set: { viewModel.build.setEV($0, of: selection) }),
                maximum: StatisticsBuild.maximumEV,
                step: StatisticsBuild.evStep,
                color: selection.color
            )
        }
        .calculatorCard()
    }

    private var selectedTitle: some View {
        HStack(spacing: 6) {
            Image(systemName: selection.symbolName)
                .foregroundStyle(selection.color)
                .accessibilityHidden(true)
            Text(selection.title)
        }
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
    }

    private var remainingEVs: some View {
        Text("EVs left: \(build.remainingEVs)")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }
}

/// A slider with its value and with buttons for the smallest changes.
private struct StatisticSlider: View {
    let title: LocalizedStringKey
    @Binding var value: Int
    let maximum: Int
    let step: Int
    let color: Color

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .fontWeight(.semibold)
                Spacer()
                Text(value, format: .number).fontWeight(.semibold)
                    + Text(verbatim: " / \(maximum)").foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .monospacedDigit()
            .accessibilityHidden(true)

            HStack(spacing: 2) {
                stepButton("Decrease \(Text(title))", symbol: "minus", change: -step)
                    .disabled(value == 0)
                Slider(
                    value: Binding(get: { Double(value) }, set: { value = Int($0) }),
                    in: 0...Double(maximum),
                    step: Double(step)
                )
                .tint(color)
                .accessibilityLabel(Text(title))
                .accessibilityValue(Text(value, format: .number))
                stepButton("Increase \(Text(title))", symbol: "plus", change: step)
                    .disabled(value == maximum)
            }
        }
    }

    private func stepButton(_ label: LocalizedStringKey, symbol: String, change: Int) -> some View {
        Button {
            value += change
        } label: {
            Image(systemName: symbol)
                .fontWeight(.semibold)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(Text(label))
    }
}

private struct MenuIndicator: View {
    var body: some View {
        Image(systemName: "chevron.up.chevron.down")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}

private extension View {
    func calculatorCard(padding: CGFloat = 14) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity)
            .background(.background.secondary, in: .rect(cornerRadius: 20))
    }
}
