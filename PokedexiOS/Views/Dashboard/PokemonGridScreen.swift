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
    /// Those caught in a game. `nil` hides the buttons to mark them.
    var caught: Set<Int16>?
    var onToggleCaught: (Int16) -> Void = { _ in }
    @ScaledMetric(relativeTo: .subheadline) private var minimumWidth: CGFloat = 104
    @Namespace private var transition

    init(listings: [PokemonListing], caught: Set<Int16>?, onToggleCaught: @escaping (Int16) -> Void) {
        self.listings = listings
        self.caught = caught
        self.onToggleCaught = onToggleCaught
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
                .overlay(alignment: .topTrailing) {
                    if let caught {
                        CaughtButton(
                            name: listing.form?.localizedName() ?? listing.pokemon.localizedName(),
                            isCaught: caught.contains(listing.id)
                        ) {
                            onToggleCaught(listing.id)
                        }
                    }
                }
            }
        }
    }
}

private struct CaughtButton: View {
    let name: String
    let isCaught: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isCaught ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isCaught ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isCaught)
        .accessibilityLabel(isCaught ? Text("Remove \(name) from caught") : Text("Mark \(name) as caught"))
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
