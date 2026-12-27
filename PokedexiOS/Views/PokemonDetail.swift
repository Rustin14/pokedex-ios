//
//  PokemonDetail.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokemonDetail: View {
    // MARK: Properties
    @ObservedObject var viewModel: PokemonDetailViewModel

    var body: some View {
        PokemonDetailContent(
            pokemon: viewModel.pokemon,
            baseStatistics: viewModel.baseStatistics,
            map: viewModel.map,
            evolutions: viewModel.evolutions,
            onToggleFavorite: viewModel.toggleFavorite,
            onRetryMap: viewModel.loadMap,
            onRetryEvolutions: viewModel.loadEvolutions
        )
        .alert("Couldn't save the change", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
    }
}

private struct PokemonDetailContent: View {
    // MARK: Properties
    @ObservedObject var pokemon: Pokemon
    let baseStatistics: [PokemonDetailViewModel.Statistic]
    let map: PokemonDetailViewModel.RegionMap
    let evolutions: [EvolutionStage]?
    let onToggleFavorite: () -> Void
    let onRetryMap: () -> Void
    let onRetryEvolutions: () -> Void

    @State private var selectedAbility: PokemonAbility?

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var sectionsLayout: AnyLayout {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 32))
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            scrollContent(scrollProxy)
        }
    }

    private func scrollContent(_ scrollProxy: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                PokemonHeader(pokemon: pokemon, caption: Text(verbatim: "#\(pokemon.id)")) {
                    EmptyView()
                }

                Text(pokemon.localizedDescription())
                    .font(.body)
                    .frame(maxWidth: 640, alignment: .leading)

                DetailSection(Text("Profile")) {
                    PokemonProfileView(pokemon: pokemon, selectedAbility: $selectedAbility)
                        .padding(16)
                }

                sectionsLayout {
                    if !baseStatistics.isEmpty {
                        DetailSection(Text("Base Statistics")) {
                            VStack(spacing: 0) {
                                BaseStatisticsView(
                                    statistics: baseStatistics,
                                    color: pokemon.types.first?.color ?? .accentColor
                                )
                                .padding(16)
                                Divider()
                                    .padding(.leading, 16)
                                calculatorLink
                            }
                        }
                    }

                    if let region = pokemon.homeRegion {
                        DetailSection(Text("Region")) {
                            regionContent(region)
                        }
                    }
                }

                TypeDefenseSection(types: pokemon.types)

                DetailSection(Text("Evolutions")) {
                    evolutionsContent
                }

                let forms = pokemon.regionalForms
                if !forms.isEmpty {
                    DetailSection(Text("Regional Forms")) {
                        RegionalFormsView(pokemon: pokemon, forms: forms)
                    }
                }
            }
            .contentShape(.rect)
            .overlayPreferenceValue(SelectedAbilityKey.self) { selection in
                GeometryReader { geometry in
                    if let selection {
                        AbilityBubble(
                            description: selection.ability.description,
                            source: geometry[selection.bounds],
                            containerWidth: geometry.size.width
                        ) {
                            withAnimation {
                                scrollProxy.scrollTo(selection.ability, anchor: .center)
                            }
                        }
                        // The ability itself already identifies its button, which is the one to scroll to.
                        .id(selection.ability.description)
                        .transition(.opacity)
                    }
                }
            }
            // Buttons and links take their own taps, so this one only gets the rest.
            .onTapGesture {
                withAnimation(.snappy(duration: 0.2)) {
                    selectedAbility = nil
                }
            }
            .scenePadding(.horizontal)
            .padding(.bottom, 24)
            .background(alignment: .top) {
                PokemonBackdrop(pokemon: pokemon)
            }
        }
        .navigationTitle(pokemon.localizedName())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                FavoriteButton(isFavorite: pokemon.isFavorite) {
                    withAnimation {
                        onToggleFavorite()
                    }
                }
            }
        }
    }

    private var calculatorLink: some View {
        NavigationLink {
            StatisticsCalculatorView(pokemon: pokemon)
        } label: {
            HStack {
                Text("Calculate Final Statistics")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var evolutionsContent: some View {
        if let evolutions {
            if evolutions.count > 1 {
                EvolutionLineView(stages: evolutions, current: pokemon)
            } else {
                Text("This Pokémon doesn't evolve.")
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            VStack(spacing: 12) {
                Text("Couldn't load the evolutions")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Retry", action: onRetryEvolutions)
                    .buttonStyle(.bordered)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
        }
    }

    /// The map needs a connection the first time, so the name has to stand on its own.
    private func regionContent(_ region: PokemonRegion) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            mapContent
            Text(LocalizedStringKey(region.rawValue))
                .font(.headline)
                .padding(16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var mapContent: some View {
        switch map {
        case .unavailable:
            EmptyView()
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 240)
                .accessibilityLabel("Loading map…")
        case .loaded(let image):
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
        case .failed:
            VStack(spacing: 12) {
                Label("Couldn't load the map", systemImage: "map")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Retry", action: onRetryMap)
                    .buttonStyle(.bordered)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 240)
        }
    }
}

/// Part of a detail screen, with its title above a card.
struct DetailSection<Content: View>: View {
    let title: Text
    let content: Content

    init(_ title: Text, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            content
                .background(.background.secondary)
                .clipShape(.rect(cornerRadius: 20))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct BaseStatisticsView: View {
    let statistics: [PokemonDetailViewModel.Statistic]
    let color: Color

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 14) {
            ForEach(statistics) { statistic in
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(statistic.title)
                        HStack(spacing: 12) {
                            bar(for: statistic)
                            value(of: statistic)
                        }
                    }
                    .modifier(StatisticAccessibility(statistic: statistic))
                } else {
                    // Modifiers on a `GridRow` apply to every cell, so only the first one is read.
                    GridRow {
                        Text(statistic.title)
                            .foregroundStyle(.secondary)
                            .modifier(StatisticAccessibility(statistic: statistic))
                        value(of: statistic)
                            .gridColumnAlignment(.trailing)
                            .accessibilityHidden(true)
                        bar(for: statistic)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .font(.subheadline)
    }

    private func value(of statistic: PokemonDetailViewModel.Statistic) -> some View {
        Text(statistic.value, format: .number)
            .fontWeight(.semibold)
            .monospacedDigit()
    }

    private func bar(for statistic: PokemonDetailViewModel.Statistic) -> some View {
        let progress = min(max(Double(statistic.value) / 255, 0), 1)
        return Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 8)
            .frame(minWidth: 80)
    }
}

/// Reads each statistic as a single element with its value.
private struct StatisticAccessibility: ViewModifier {
    let statistic: PokemonDetailViewModel.Statistic

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(statistic.title))
            .accessibilityValue(Text(statistic.value, format: .number))
    }
}
