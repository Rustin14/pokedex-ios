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
                            PokedexConfiguration(
                                configurationViewModel: PokedexConfigurationViewModel(),
                                usesParentNavigation: true
                            )
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                    }
                }
        }
        .alert("Couldn't load Pokémon", isPresented: $viewModel.showReadError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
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
            ProgressView("Loading Pokémon…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load Pokémon", systemImage: "exclamationmark.triangle")
            } description: {
                Text("Something went wrong. Please try again.")
            } actions: {
                Button("Retry", action: viewModel.retry)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
        case .empty:
            ContentUnavailableView {
                Label("No Pokémon available", systemImage: "rectangle.stack")
            } actions: {
                Button("Import Again", action: viewModel.importAgain)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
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

                section("Types") {
                    PokemonTypeGrid(types: dashboard.types)
                        .scenePadding(.horizontal)
                }
            }
            .padding(.bottom, 24)
            .background(alignment: .top) {
                PokemonBackdrop(pokemon: dashboard.featured)
            }
        }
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
