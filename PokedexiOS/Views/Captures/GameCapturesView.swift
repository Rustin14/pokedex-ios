//
//  GameCapturesView.swift
//  PokedexiOS
//

import SwiftUI

/// The Pokémon of a game, to mark those that are caught.
struct GameCapturesView: View {
    @StateObject private var captures: GameCapturesViewModel
    @StateObject private var pokedex: PokedexListViewModel
    @State private var showsProgress = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// On an iPad, the progress card goes above its button. Without that much room, it's a sheet.
    private var hasFloatingCard: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }

    init(
        captures: @autoclosure @escaping @MainActor () -> GameCapturesViewModel,
        pokedex: @autoclosure @escaping @MainActor () -> PokedexListViewModel
    ) {
        _captures = StateObject(wrappedValue: captures())
        _pokedex = StateObject(wrappedValue: pokedex())
    }

    var body: some View {
        Group {
            if let caught = captures.caught {
                if let sections = pokedex.filteredSections {
                    list(of: sections, caught: caught)
                } else {
                    PokemonCollectionView(state: pokedex.state, onRetry: pokedex.retry) {
                        EmptyPokedexView(onImport: pokedex.importAgain)
                    }
                }
            } else {
                LoadFailureView(onRetry: captures.load)
            }
        }
        .onAppear {
            pokedex.fetchAllPokemons()
        }
        .readErrorAlert(isPresented: $pokedex.showError)
        .alert("Couldn't save the change", isPresented: $captures.showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
        .navigationTitle(LocalizedStringKey(captures.game.rawValue))
        .navigationBarTitleDisplayMode(.inline)
        // Always visible, because the title is small and these lists are long.
        .searchable(text: $pokedex.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
    }

    private func list(of sections: [PokedexSection], caught: Set<Int16>) -> some View {
        List(sections) { section in
            Section {
                ForEach(section.listings) { listing in
                    CaptureRow(listing: listing, isCaught: caught.contains(listing.id)) {
                        captures.toggleCaught(listing.id)
                    }
                }
            } header: {
                if let title = section.title {
                    Text(LocalizedStringKey(title))
                        .font(.headline)
                }
            }
        }
        .listStyle(.plain)
        // The last rows can be scrolled above the progress button.
        .contentMargins(.bottom, 96, for: .scrollContent)
        // The other Pokédex starts from the top.
        .id(pokedex.filter)
        .overlay {
            if sections.isEmpty {
                ContentUnavailableView.search(text: pokedex.searchText)
            }
        }
        .overlay {
            if hasFloatingCard && showsProgress {
                // A tap outside the card only closes it.
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture(perform: toggleProgress)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            VStack(alignment: .trailing, spacing: 12) {
                // A popover isn't used because its arrow can't be removed.
                if hasFloatingCard && showsProgress {
                    progressCard(caught: caught)
                        .frame(width: 360)
                        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 28))
                        .clipShape(.rect(cornerRadius: 28))
                        .shadow(color: .black.opacity(0.2), radius: 24, y: 8)
                        .accessibilityAction(.escape, toggleProgress)
                        .transition(
                            reduceMotion ? .opacity : .scale(scale: 0.1, anchor: .bottomTrailing).combined(with: .opacity)
                        )
                }
                CaptureProgressButton(
                    progress: CaptureProgress(of: pokedex.gameSections, caught: caught),
                    action: toggleProgress
                )
            }
            .scenePadding()
        }
        .sheet(isPresented: Binding { showsProgress && !hasFloatingCard } set: { showsProgress = $0 }) {
            progressCard(caught: caught)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if captures.game.lastNationalNumber != nil {
                Picker("Pokédex", selection: $pokedex.filter.isNational) {
                    Text("Original").tag(false)
                    Text("National").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
        }
    }

    private func progressCard(caught: Set<Int16>) -> some View {
        CaptureProgressCard(
            game: captures.game,
            isNational: pokedex.filter.isNational,
            sections: pokedex.gameSections,
            caught: caught
        )
    }

    private func toggleProgress() {
        withAnimation(.snappy) {
            showsProgress.toggle()
        }
    }
}

/// The whole row marks the Pokémon, so it's easy to go through the list.
private struct CaptureRow: View {
    let listing: PokemonListing
    let isCaught: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var name: String {
        listing.form?.localizedName() ?? listing.pokemon.localizedName()
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                PokemonArtwork(pokemon: listing.pokemon, form: listing.form)
                    .frame(width: 48, height: 48)
                // With large text, the name needs the whole width.
                let texts = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
                texts {
                    Text(verbatim: "#\(listing.number)")
                        // Gray isn't legible enough over the green.
                        .foregroundStyle(isCaught ? .primary : .secondary)
                        .monospacedDigit()
                    Text(name)
                }
                Spacer(minLength: 0)
                if isCaught {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white, Color(red: 0.08, green: 0.5, blue: 0.24))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowBackground(isCaught ? Color.green.opacity(0.35) : Color.clear)
        .animation(.snappy, value: isCaught)
        .sensoryFeedback(.selection, trigger: isCaught)
        .accessibilityLabel(isCaught ? Text("Remove \(name) from caught") : Text("Mark \(name) as caught"))
        .accessibilityValue(Text(verbatim: "#\(listing.number)"))
    }
}
