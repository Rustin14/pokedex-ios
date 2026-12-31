//
//  PokemonPicker.swift
//  PokedexiOS
//

import SwiftUI

/// What `PokemonPicker` can offer.
protocol PokemonPickerOption: Identifiable {
    var number: Int { get }
    var types: [PokemonTypeEnum] { get }
    var artworkURL: URL? { get }

    func localizedName(in language: PokemonLanguage) -> String
    func matchesNameOrNumber(_ query: String) -> Bool
}

extension Pokemon: PokemonPickerOption {
    var number: Int { Int(id) }
}

extension ChampionsPokemon: PokemonPickerOption {
    var types: [PokemonTypeEnum] { type }
    var artworkURL: URL? { image.artworkURL }

    func localizedName(in language: PokemonLanguage) -> String {
        name.localized(in: language)
    }

    func matchesNameOrNumber(_ query: String) -> Bool {
        query.isEmpty || [name.english, name.spanish].contains { $0.localizedStandardContains(query) }
            || [String(number), "#\(number)"].contains(query)
    }
}

/// List to choose a Pokémon by name or number, with the favorites first. Made for a sheet.
struct PokemonPicker<Option: PokemonPickerOption>: View {
    let options: [Option]
    /// National numbers.
    let favorites: Set<Int>
    /// National numbers of those shown but not available, because the team already has them.
    var taken: Set<Int> = []
    var title: LocalizedStringKey = "Pokédex"
    var canFilterByType = false
    let onSelect: (Option) -> Void

    @State private var searchText: String = .empty
    @State private var type: PokemonTypeEnum?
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
                        .tint(.secondary)
                    }
                    if canFilterByType {
                        ToolbarItem(placement: .topBarTrailing) {
                            typeMenu
                        }
                    }
                }
        }
    }

    private var typeMenu: some View {
        Menu {
            Picker("Type", selection: $type) {
                Text("All Types").tag(PokemonTypeEnum?.none)
                ForEach(PokemonTypeEnum.allCases, id: \.self) { type in
                    Label {
                        Text(type.title)
                    } icon: {
                        Image(systemName: type.symbolName)
                    }
                    .tag(Optional(type))
                }
            }
        } label: {
            Label(
                "Filter",
                systemImage: type == nil
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
        .accessibilityValue(type.map { Text($0.title) } ?? Text(verbatim: .empty))
    }

    @ViewBuilder
    private var content: some View {
        let matches = options.filter { option in
            option.matchesNameOrNumber(query) && (type.map(option.types.contains) ?? true)
        }
        if matches.isEmpty, type != nil {
            ContentUnavailableView {
                Label("No matching Pokémon", systemImage: "line.3.horizontal.decrease.circle")
            } actions: {
                Button("Clear Filters") {
                    type = nil
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        } else if matches.isEmpty, !query.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            List {
                let favorites = query.isEmpty ? matches.filter { favorites.contains($0.number) } : []
                if !favorites.isEmpty {
                    Section("Favorites") {
                        rows(favorites)
                    }
                }
                Section(title) {
                    rows(matches)
                }
            }
        }
    }

    private func rows(_ options: [Option]) -> some View {
        ForEach(options) { option in
            let isTaken = taken.contains(option.number)
            Button {
                onSelect(option)
                dismiss()
            } label: {
                row(option, isTaken: isTaken)
            }
            .buttonStyle(.plain)
            .disabled(isTaken)
        }
    }

    private func row(_ option: Option, isTaken: Bool) -> some View {
        HStack(spacing: 12) {
            PokemonArtwork(url: option.artworkURL)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(option.localizedName(in: .app))
                    .font(.headline)
                Text(verbatim: "#\(option.number)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                if isTaken {
                    Text("Already in the team")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            ForEach(option.types, id: \.self) { type in
                Image(systemName: type.symbolName)
                    .foregroundStyle(type.color)
                    .accessibilityLabel(Text(type.title))
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension PokemonPicker where Option == Pokemon {
    init(pokemon: [Pokemon], onSelect: @escaping (Pokemon) -> Void) {
        self.init(
            options: pokemon,
            favorites: Set(pokemon.filter(\.isFavorite).map(\.number)),
            onSelect: onSelect
        )
    }
}
