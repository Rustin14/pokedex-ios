//
//  TeamView.swift
//  PokedexiOS
//

import SwiftUI

/// A team as cards that slide sideways and fill the room between the bars.
struct TeamView: View {
    /// Where the chosen Pokémon goes.
    private enum Choice: Identifiable {
        case newMember
        case member(Int)

        var id: Int? { position }

        var position: Int? {
            if case .member(let position) = self { position } else { nil }
        }
    }

    let team: Team
    @ObservedObject var viewModel: TeamsViewModel
    /// Shows the copy instead of this team.
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    /// Optional because `scrollPosition` needs it.
    @State private var page: Int? = 0
    @State private var choice: Choice?
    @State private var renamed: Team?
    @State private var isReordering = false
    @State private var shownMember: TeamMember?

    private var pageCount: Int {
        min(team.members.count + 1, Team.maximumSize)
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geometry in
                cards(containerWidth: geometry.size.width)
            }
            // iPhone Duo can have the bars at one side, and the next card would show below them.
            .clipped()
            // Above the dots.
            .undoBanner(viewModel: viewModel) { change in
                withAnimation { page = change.position }
            }
            TeamPageControl(page: Binding { page ?? 0 } set: { page = $0 }, count: pageCount)
        }
        .padding(.top, 8)
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(team.name)
                        .font(.headline)
                    Text(team.format.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }
            ToolbarItem(placement: .topBarTrailing) {
                menu
            }
        }
        .renameAlert(for: $renamed, onRename: viewModel.rename)
        .sheet(item: $choice, content: picker)
        .sheet(isPresented: $isReordering) {
            TeamOrderView(team: team, viewModel: viewModel)
        }
        .navigationDestination(item: $shownMember, destination: detail)
    }

    @ViewBuilder
    private func detail(of member: TeamMember) -> some View {
        if let pokemon = viewModel.pokemon(of: member), let entry = viewModel.pokedexEntry(of: pokemon) {
            // The Pokédex only has the regional forms.
            if let form = (entry.forms as? Set<PokemonForm>)?.first(where: { Int($0.id) == pokemon.formID }) {
                RegionalFormDetail(pokemon: entry, formID: form.id)
            } else {
                PokemonDetailScreen(pokemon: entry)
            }
        } else {
            // The Pokédex is still being imported.
            ContentUnavailableView("No Pokémon available", systemImage: "rectangle.stack")
        }
    }

    private var menu: some View {
        Menu {
            Button("Rename", systemImage: "pencil") {
                renamed = team
            }
            Picker("Format", selection: Binding { team.format } set: { viewModel.setFormat($0, of: team) }) {
                ForEach(TeamFormat.allCases, id: \.self) { format in
                    Text(format.title).tag(format)
                }
            }
            .pickerStyle(.inline)
            if team.members.count > 1 {
                Button("Reorder Pokémon", systemImage: "arrow.up.arrow.down") {
                    isReordering = true
                }
            }
            Button("Duplicate Team", systemImage: "plus.square.on.square", action: onDuplicate)
            Button("Delete Team", systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
            Label("Team Options", systemImage: "ellipsis")
        }
    }

    private func picker(for choice: Choice) -> some View {
        PokemonPicker(
            options: viewModel.allowedPokemon(for: team),
            favorites: viewModel.favoriteNumbers(),
            taken: viewModel.takenNumbers(in: team, replacing: choice.position),
            title: "Regulation \(team.regulation)",
            canFilterByType: true
        ) { pokemon in
            if let position = choice.position {
                viewModel.replaceMember(at: position, of: team, with: pokemon)
            } else {
                viewModel.add(pokemon, to: team)
            }
        }
    }

    private func cards(containerWidth: CGFloat) -> some View {
        // The margins let the next card show, and center the cards where they can't be wider.
        let width = max(min(containerWidth - 48, 520), 0)
        return ScrollView(.horizontal) {
            // Every card is measured at once, so all of them use the same layout.
            ViewThatFits(in: .vertical) {
                ForEach(TeamCardLayout.allCases, id: \.self) { layout in
                    row(layout, cardWidth: width)
                }
                row(nil, cardWidth: width)
            }
        }
        .contentMargins(.horizontal, (containerWidth - width) / 2, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
    }

    /// Without a layout, the cards scroll vertically.
    private func row(_ layout: TeamCardLayout?, cardWidth: CGFloat) -> some View {
        HStack(spacing: 10) {
            ForEach(0..<pageCount, id: \.self) { index in
                card(at: index, layout: layout)
                    .frame(width: cardWidth)
                    .frame(maxHeight: .infinity)
            }
        }
        .scrollTargetLayout()
    }

    @ViewBuilder
    private func card(at index: Int, layout: TeamCardLayout?) -> some View {
        if team.members.indices.contains(index) {
            let member = team.members[index]
            let pokemon = viewModel.pokemon(of: member)
            Group {
                if let pokemon {
                    TeamCard(pokemon: pokemon, member: member, layout: layout)
                } else {
                    UnknownTeamCard(member: member)
                }
            }
            .overlay(alignment: .topTrailing) {
                TeamCardMenu(
                    name: pokemon?.name.localized() ?? member.pokemonID,
                    onReplace: { choice = .member(index) },
                    onShow: pokemon == nil ? nil : { shownMember = member },
                    onRemove: { withAnimation { viewModel.removeMember(at: index, of: team) } }
                )
                .padding(8)
            }
        } else {
            EmptyTeamCard {
                choice = .newMember
            }
        }
    }
}

/// Sheet to sort the Pokémon of a team. Each move is saved right away.
private struct TeamOrderView: View {
    let team: Team
    @ObservedObject var viewModel: TeamsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(team.members) { member in
                    let pokemon = viewModel.pokemon(of: member)
                    HStack(spacing: 12) {
                        PokemonArtwork(url: pokemon?.image.artworkURL)
                            .frame(width: 44, height: 44)
                        Text(pokemon?.name.localized() ?? member.pokemonID)
                            .font(.headline)
                    }
                }
                .onMove { viewModel.moveMembers(of: team, from: $0, to: $1) }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Reorder Pokémon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                    .tint(.secondary)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// The system page dots, which VoiceOver can also adjust.
private struct TeamPageControl: UIViewRepresentable {
    @Binding var page: Int
    let count: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIPageControl {
        let control = UIPageControl()
        control.currentPageIndicatorTintColor = .label
        control.pageIndicatorTintColor = .tertiaryLabel
        control.addTarget(context.coordinator, action: #selector(Coordinator.pageChanged), for: .valueChanged)
        return control
    }

    func updateUIView(_ control: UIPageControl, context: Context) {
        context.coordinator.onChange = { page in
            withAnimation { self.page = page }
        }
        control.numberOfPages = count
        control.currentPage = page
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIPageControl, context: Context) -> CGSize? {
        uiView.intrinsicContentSize
    }

    @MainActor
    final class Coordinator: NSObject {
        var onChange: (Int) -> Void = { _ in }

        @objc func pageChanged(_ control: UIPageControl) {
            onChange(control.currentPage)
        }
    }
}
