//
//  PokemonGridScreen.swift
//  PokedexiOS
//

import SwiftUI

/// Grid with the Pokémon of a type or a region.
struct PokemonGridScreen: View {
    let group: PokemonGroup

    var body: some View {
        ScrollView {
            PokemonGrid(pokemon: group.pokemon)
                .scenePadding()
        }
        .navigationTitle(LocalizedStringKey(group.id))
        .navigationBarTitleDisplayMode(.large)
    }
}

struct PokemonGrid: View {
    let listings: [PokemonListing]
    @ScaledMetric(relativeTo: .subheadline) private var minimumWidth: CGFloat = 104
    @Namespace private var transition

    init(listings: [PokemonListing]) {
        self.listings = listings
    }

    init(pokemon: [Pokemon]) {
        listings = pokemon.map { PokemonListing(pokemon: $0) }
    }

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 16, alignment: .top)],
            spacing: 20
        ) {
            ForEach(listings) { listing in
                PokemonLink(pokemon: listing.pokemon, form: listing.form, namespace: transition) {
                    PokemonCard(pokemon: listing.pokemon, form: listing.form, number: listing.number)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Opens the detail of a Pokémon or of one of its regional forms, growing from the place where it was tapped.
struct PokemonLink<Label: View>: View {
    let pokemon: Pokemon
    var form: PokemonForm?
    let namespace: Namespace.ID
    @ViewBuilder let label: Label

    var body: some View {
        NavigationLink {
            destination
                .navigationTransition(.zoom(sourceID: pokemon.objectID, in: namespace))
        } label: {
            label
        }
        .matchedTransitionSource(id: pokemon.objectID, in: namespace)
    }

    @ViewBuilder
    private var destination: some View {
        if let form {
            RegionalFormDetail(pokemon: pokemon, formID: form.id)
        } else {
            PokemonDetailScreen(pokemon: pokemon)
        }
    }
}

/// Keeps the detail's view model while the screen it comes from is updated.
private struct PokemonDetailScreen: View {
    @StateObject private var viewModel: PokemonDetailViewModel

    init(pokemon: Pokemon) {
        _viewModel = StateObject(wrappedValue: PokemonDetailViewModel(pokemon: pokemon))
    }

    var body: some View {
        PokemonDetail(viewModel: viewModel)
    }
}
