//
//  PokemonDashboardView.swift
//  PokedexiOS
//

import SwiftUI

/// Home screen. The same layout adapts to iPhone and iPad.
struct PokemonDashboardView: View {
    @StateObject private var viewModel: PokemonDashboardViewModel
    private let onShowFavorites: () -> Void
    @Namespace private var transition
    /// The featured Pokémon can also be a favorite, and each one has to open from its own place.
    @Namespace private var favoritesTransition
    @ScaledMetric(relativeTo: .subheadline) private var cardWidth: CGFloat = 132
    @State private var showsTypes = false

    init(
        viewModel: @autoclosure @escaping @MainActor () -> PokemonDashboardViewModel,
        onShowFavorites: @escaping () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.onShowFavorites = onShowFavorites
    }

    var body: some View {
        NavigationStack {
            content
                // Inside the stack, it also runs on return from a detail, where favorites may have changed.
                .onAppear(perform: viewModel.load)
                .navigationTitle("Home")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                }
        }
        .readErrorAlert(isPresented: $viewModel.showReadError)
        .alert("Couldn't save the change", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingView()
        case .failed:
            LoadFailureView(onRetry: viewModel.retry)
        case .empty:
            EmptyPokedexView(onImport: viewModel.importAgain)
        case .content(let dashboard):
            scrollContent(for: dashboard)
        }
    }

    private func scrollContent(for dashboard: PokemonDashboard) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                FeaturedPokemonView(pokemon: dashboard.featured, namespace: transition) {
                    withAnimation {
                        viewModel.toggleFavorite(dashboard.featured)
                    }
                }
                .scenePadding(.horizontal)

                favorites(dashboard.favorites)
                regions(dashboard.regions)

                types(of: dashboard)
                    .scenePadding(.horizontal)
            }
            .padding(.bottom, 24)
            .background(alignment: .top) {
                PokemonBackdrop(pokemon: dashboard.featured)
            }
        }
    }

    private func types(of dashboard: PokemonDashboard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            DisclosureGroup(isExpanded: $showsTypes) {
                PokemonTypeGrid(types: dashboard.types)
                    .padding(.top, 12)
            } label: {
                HStack(spacing: 12) {
                    Text("Types")
                        .font(.title2.bold())
                        .foregroundStyle(Color.primary)
                        .accessibilityAddTraits(.isHeader)
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                    if !showsTypes {
                        PokemonTypeStack(types: dashboard.types)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            referenceLink("Type Chart", description: "Strengths and weaknesses of each type") {
                TypeChartView()
            }
            referenceLink("Natures", description: "The statistic each one raises and lowers") {
                NaturesView()
            }
            referenceLink("Statistics Calculator", description: "Final values with nature, IVs and EVs") {
                StatisticsCalculatorView(pokemon: dashboard.featured)
            }
            referenceLink("Compare", description: "Two Pokémon face to face") {
                ComparisonView(pokemon: dashboard.pokemon)
            }
        }
    }

    private func referenceLink(
        _ title: LocalizedStringKey,
        description: LocalizedStringKey,
        @ViewBuilder destination: () -> some View
    ) -> some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .background(.background.secondary, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func favorites(_ pokemon: [Pokemon]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onShowFavorites) {
                HStack(spacing: 6) {
                    Text("Favorites")
                        .font(.title2.bold())
                    Image(systemName: "chevron.forward")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .scenePadding(.horizontal)

            if pokemon.isEmpty {
                Label("Tap the star on a Pokémon to keep it here.", systemImage: "star")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.background.secondary, in: .rect(cornerRadius: 16))
                    .scenePadding(.horizontal)
            } else {
                shelf {
                    ForEach(pokemon) { pokemon in
                        PokemonLink(pokemon: pokemon, namespace: favoritesTransition) {
                            PokemonCard(pokemon: pokemon)
                                .frame(width: cardWidth)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func regions(_ regions: [PokemonGroup]) -> some View {
        section("Regions") {
            shelf {
                ForEach(regions) { region in
                    NavigationLink {
                        PokemonGridScreen(group: region)
                    } label: {
                        regionCard(region)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func regionCard(_ region: PokemonGroup) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: -12) {
                ForEach(region.pokemon.prefix(3)) { pokemon in
                    PokemonArtwork(pokemon: pokemon)
                        .frame(width: 64, height: 64)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(region.id))
                    .font(.headline)
                Text("\(region.pokemon.count) Pokémon")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func section(
        _ title: LocalizedStringKey,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .scenePadding(.horizontal)
            content()
        }
    }

    private func shelf(@ViewBuilder content: () -> some View) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 12) {
                content()
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
    }
}

#Preview {
    PokemonDashboardView(
        viewModel: PokemonDashboardViewModel(
            pokedex: PokedexListViewModel(importer: PokemonImportService())
        ),
        onShowFavorites: {}
    )
}
