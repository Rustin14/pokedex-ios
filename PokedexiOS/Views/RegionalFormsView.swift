//
//  RegionalFormsView.swift
//  PokedexiOS
//

import SwiftUI

/// The regional forms of a Pokémon. Each one opens its own screen.
struct RegionalFormsView: View {
    let pokemon: Pokemon
    let forms: [PokemonForm]

    @Namespace private var transition

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(forms, id: \.id) { form in
                NavigationLink {
                    RegionalFormDetail(pokemon: pokemon, formID: form.id)
                        .navigationTransition(.zoom(sourceID: form.id, in: transition))
                } label: {
                    PokemonFormRow(pokemon: pokemon, form: form)
                }
                .buttonStyle(.plain)
                .matchedTransitionSource(id: form.id, in: transition)
            }
        }
    }
}

/// Leads to a Pokémon or to one of its regional forms.
private struct PokemonFormRow: View {
    @ObservedObject var pokemon: Pokemon
    /// `nil` for the original Pokémon.
    var form: PokemonForm?

    var body: some View {
        HStack(spacing: 12) {
            PokemonArtwork(pokemon: pokemon, form: form)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 4) {
                Text(form?.localizedName() ?? pokemon.localizedName())
                    .font(.body.weight(.medium))
                PokemonTypesRow(types: form?.types ?? pokemon.types)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Types, weaknesses and resistances of a regional form. The rest is in the detail of the original Pokémon.
struct RegionalFormDetail: View {
    @ObservedObject var pokemon: Pokemon
    /// An import replaces the stored forms, so the form is looked up every time.
    let formID: Int16

    @Namespace private var transition

    var body: some View {
        if let form = pokemon.regionalForms.first(where: { $0.id == formID }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    PokemonHeader(pokemon: pokemon, form: form, caption: Text(verbatim: "#\(pokemon.id)")) {
                        EmptyView()
                    }
                    DetailSection(Text("Original Pokémon")) {
                        PokemonLink(pokemon: pokemon, namespace: transition) {
                            PokemonFormRow(pokemon: pokemon)
                        }
                        .buttonStyle(.plain)
                    }
                    TypeDefenseSection(types: form.types)
                }
                .scenePadding(.horizontal)
                .padding(.bottom, 24)
                .background(alignment: .top) {
                    PokemonBackdrop(pokemon: pokemon, form: form)
                }
            }
            .navigationTitle(form.localizedName())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
        }
    }
}
