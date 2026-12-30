//
//  PokedexTabView.swift
//  PokedexiOS
//

import SwiftUI

/// Main navigation: a tab bar on iPhone, and a tab bar that can become a sidebar on iPad.
struct PokedexTabView: View {
    private enum Section: Hashable {
        case home
        case pokedex
        case favorites
        case captures
        case teams
    }

    let importer: PokemonImporting
    @State private var selection: Section = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: Section.home) {
                PokemonDashboardView(
                    viewModel: PokemonDashboardViewModel(pokedex: PokedexListViewModel(importer: importer)),
                    onShowFavorites: { selection = .favorites }
                )
            }

            Tab("Pokédex", systemImage: "square.grid.2x2", value: Section.pokedex) {
                PokedexList(viewModel: PokedexListViewModel(importer: importer))
            }

            Tab("Favorites", systemImage: "star", value: Section.favorites) {
                PokedexFavoriteList()
            }

            Tab("Captures", image: "captures", value: Section.captures) {
                CapturesView(importer: importer)
            }

            Tab("Teams", systemImage: "person.3", value: Section.teams) {
                TeamsView(pokedex: PokedexListViewModel(importer: importer))
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .minimizesTabBarOnScroll()
    }
}
