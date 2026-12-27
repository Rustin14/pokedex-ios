//
//  PokemonPicker.swift
//  PokedexiOS
//

import SwiftUI

/// List to choose a Pokémon by name or number, with the favorites first. Made for a sheet.
struct PokemonPicker: View {
    let pokemon: [Pokemon]
    let onSelect: (Pokemon) -> Void

    @State private var searchText: String = .empty
    @Environment(\.dismiss) private var dismiss

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            content
                .searchable(
                    text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Name or number"
                )
                .autocorrectionDisabled()
                .navigationTitle("Choose a Pokémon")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") {
                            dismiss()
                        }
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        let matches = pokemon.filter { $0.matchesNameOrNumber(query) }
        if matches.isEmpty, !query.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            List {
                let favorites = query.isEmpty ? matches.filter(\.isFavorite) : []
                if !favorites.isEmpty {
                    Section("Favorites") {
                        rows(favorites)
                    }
                }
                Section("Pokédex") {
                    rows(matches)
                }
            }
        }
    }

    private func rows(_ pokemon: [Pokemon]) -> some View {
        ForEach(pokemon) { pokemon in
            Button {
                onSelect(pokemon)
                dismiss()
            } label: {
                row(pokemon)
            }
            .buttonStyle(.plain)
        }
    }

    private func row(_ pokemon: Pokemon) -> some View {
        HStack(spacing: 12) {
            PokemonArtwork(pokemon: pokemon)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(pokemon.localizedName())
                    .font(.headline)
                Text(verbatim: "#\(pokemon.id)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            ForEach(pokemon.types, id: \.self) { type in
                Image(systemName: type.symbolName)
                    .foregroundStyle(type.color)
                    .accessibilityLabel(Text(type.title))
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
