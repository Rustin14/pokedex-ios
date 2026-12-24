//
//  PokedexList.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexList: View {
    @StateObject private var viewModel: PokedexListViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(viewModel: @autoclosure @escaping @MainActor () -> PokedexListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            Group {
                if let sections = viewModel.filteredSections {
                    filteredContent(sections)
                } else {
                    PokemonCollectionView(state: viewModel.state, onRetry: viewModel.retry) {
                        ContentUnavailableView {
                            Label("No Pokémon available", systemImage: "rectangle.stack")
                        } actions: {
                            Button("Import Again", action: viewModel.importAgain)
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                        }
                    }
                }
            }
            .toolbar {
                if viewModel.filter.isActive {
                    activeFiltersItem
                    // Leaves the room of the small title, shown while scrolling, to the filters.
                    ToolbarItem(placement: .principal) {
                        Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    filterMenu
                }
            }
            .onAppear {
                viewModel.fetchAllPokemons()
            }
            .readErrorAlert(isPresented: $viewModel.showError)
            .alert("Couldn't save the change", isPresented: $viewModel.showSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Something went wrong. Please try again.")
            }
            .navigationTitle("Pokédex")
            .searchable(text: $viewModel.searchText, prompt: "Search")
        }
    }

    /// Right above the large title.
    @ToolbarContentBuilder
    private var activeFiltersItem: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                activeFilters
            }
            // Each button already has its own glass.
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                activeFilters
            }
        }
    }

    private var activeFilters: some View {
        HStack(spacing: 8) {
            if let game = viewModel.filter.game {
                activeFilterButton(game.rawValue) { viewModel.filter.game = nil }
            }
            if let region = viewModel.filter.region {
                activeFilterButton(region.rawValue) { viewModel.filter.region = nil }
                    // The longest names are those of the games, so they are the ones shortened.
                    .layoutPriority(1)
            }
        }
        // The toolbar hides the names if the width is flexible, and moves every button to a menu if it doesn't fit.
        // On iPad, the tab bar takes the center of the same row.
        .frame(width: sizeClass == .regular ? 170 : 270, alignment: .leading)
    }

    private func activeFilterButton(_ title: String, onRemove: @escaping () -> Void) -> some View {
        Button(action: onRemove) {
            HStack(spacing: 4) {
                Text(LocalizedStringKey(title))
                    .lineLimit(1)
                Image(systemName: "xmark")
                    .imageScale(.small)
            }
            .font(.subheadline.weight(.medium))
        }
        .glassButtonStyle()
        .accessibilityLabel(Text(LocalizedStringKey(title)))
        .accessibilityHint("Removes the filter")
    }

    private var filterMenu: some View {
        Menu {
            Picker("Region", selection: $viewModel.filter.region) {
                Text("All Regions").tag(PokemonRegion?.none)
                ForEach(PokemonRegion.allCases, id: \.self) { region in
                    Text(LocalizedStringKey(region.rawValue)).tag(Optional(region))
                }
            }
            .pickerStyle(.menu)

            Picker("Game", selection: $viewModel.filter.game) {
                Text("All Games").tag(PokemonGame?.none)
                ForEach(PokemonGame.allCases, id: \.self) { game in
                    Text(LocalizedStringKey(game.rawValue)).tag(Optional(game))
                }
            }
            .pickerStyle(.menu)

            if viewModel.filter.isActive {
                Button("Clear Filters", systemImage: "xmark", action: clearFilters)
            }
        } label: {
            Label(
                "Filter",
                systemImage: viewModel.filter.isActive
                    ? "line.3.horizontal.decrease.circle.fill"
                    : "line.3.horizontal.decrease.circle"
            )
        }
        .accessibilityValue(viewModel.filter.isActive ? filterSummary : Text(verbatim: .empty))
    }

    /// The chosen game and region, like "Emerald · Kanto".
    private var filterSummary: Text {
        switch (viewModel.filter.game, viewModel.filter.region) {
        case (let game?, let region?):
            Text(LocalizedStringKey(game.rawValue)) + Text(verbatim: " · ") + Text(LocalizedStringKey(region.rawValue))
        case (let game?, nil):
            Text(LocalizedStringKey(game.rawValue))
        case (nil, let region?):
            Text(LocalizedStringKey(region.rawValue))
        case (nil, nil):
            Text(verbatim: .empty)
        }
    }

    @ViewBuilder
    private func filteredContent(_ sections: [PokedexSection]) -> some View {
        if sections.isEmpty {
            ContentUnavailableView {
                Label("No matching Pokémon", systemImage: "line.3.horizontal.decrease.circle")
            } description: {
                filterSummary
            } actions: {
                Button("Clear Filters", action: clearFilters)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(sections) { section in
                        VStack(alignment: .leading, spacing: 12) {
                            if let title = section.title {
                                Text(LocalizedStringKey(title))
                                    .font(.title2.bold())
                                    .accessibilityAddTraits(.isHeader)
                            }
                            if let caught = viewModel.caught {
                                CaughtProgressView(
                                    caught: section.pokedexIDs.intersection(caught).count,
                                    total: section.pokedexIDs.count
                                )
                            }
                            PokemonGrid(
                                listings: section.listings,
                                caught: viewModel.caught,
                                onToggleCaught: viewModel.toggleCaught
                            )
                        }
                    }
                }
                .scenePadding()
            }
            // Another filter starts from the top.
            .id(viewModel.filter)
        }
    }

    private func clearFilters() {
        viewModel.filter = PokedexFilter()
    }
}

/// How much of the Pokédex of a game is complete, like "120 of 202 caught".
private struct CaughtProgressView: View {
    let caught: Int
    let total: Int

    var body: some View {
        ProgressView(value: Double(caught), total: Double(total)) {
            Text("\(caught) of \(total) caught")
                .font(.subheadline)
                .monospacedDigit()
        }
    }
}

#Preview {
    PokedexList(viewModel: PokedexListViewModel(importer: PokemonImportService()))
}
