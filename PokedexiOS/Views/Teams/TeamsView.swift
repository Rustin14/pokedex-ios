//
//  TeamsView.swift
//  PokedexiOS
//

import SwiftUI

/// The teams of the user, each one leading to its cards.
struct TeamsView: View {
    @StateObject private var viewModel: TeamsViewModel
    /// The open team.
    @State private var path: [Team.ID] = []
    /// Keeps a deleted team on screen while it closes.
    @State private var closingTeam: Team?
    @State private var renamed: Team?
    @Environment(\.undoManager) private var undoManager

    init(viewModel: @autoclosure @escaping @MainActor () -> TeamsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationTitle("Teams")
                .navigationDestination(for: Team.ID.self, destination: screen)
        }
        .task(viewModel.load)
        .onChange(of: undoManager, initial: true) {
            viewModel.use(undoManager)
        }
        .alert("Couldn't save the change", isPresented: $viewModel.showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView("Loading teams…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            LoadFailureView(title: "Couldn't load the teams") {
                Task { await viewModel.retry() }
            }
        case .loaded:
            Group {
                if viewModel.teams.isEmpty {
                    ContentUnavailableView {
                        Label("No teams", systemImage: "person.3")
                    } description: {
                        Text("Create a team of up to six Pokémon for Pokémon Champions.")
                    } actions: {
                        Button("Create Team", action: createTeam)
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                    }
                } else {
                    list
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                EditButton()
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Create Team", systemImage: "plus", action: createTeam)
                            }
                        }
                }
            }
            .undoBanner(viewModel: viewModel)
        }
    }

    private var list: some View {
        List {
            ForEach(viewModel.teams) { team in
                NavigationLink(value: team.id) {
                    TeamRow(team: team, viewModel: viewModel)
                }
                .swipeActions {
                    actions(for: team)
                }
                .contextMenu {
                    actions(for: team)
                }
            }
            .onMove(perform: viewModel.moveTeams)
            .onDelete { offsets in
                offsets.map { viewModel.teams[$0] }.forEach(viewModel.delete)
            }
        }
        .renameAlert(for: $renamed, onRename: viewModel.rename)
    }

    @ViewBuilder
    private func actions(for team: Team) -> some View {
        Button("Delete", systemImage: "trash", role: .destructive) {
            withAnimation { viewModel.delete(team) }
        }
        Button("Duplicate", systemImage: "plus.square.on.square") {
            withAnimation { _ = viewModel.duplicate(team) }
        }
        .tint(.blue)
        Button("Rename", systemImage: "pencil") {
            renamed = team
        }
        .tint(.orange)
    }

    @ViewBuilder
    private func screen(for id: Team.ID) -> some View {
        if let team = viewModel.team(id) ?? closingTeam {
            TeamView(
                team: team,
                viewModel: viewModel,
                onDuplicate: { open(viewModel.duplicate(team)) },
                onDelete: {
                    closingTeam = team
                    viewModel.delete(team)
                    if viewModel.team(id) == nil {
                        path = []
                    }
                }
            )
            // A copy starts at its first card.
            .id(id)
        }
    }

    private func createTeam() {
        open(viewModel.createTeam())
    }

    private func open(_ team: Team?) {
        if let team {
            path = [team.id]
        }
    }
}

private struct TeamRow: View {
    let team: Team
    let viewModel: TeamsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(team.name)
                .font(.headline)
            HStack(spacing: 4) {
                Text(team.format.title)
                Text(verbatim: "·")
                    .accessibilityHidden(true)
                Text("\(team.members.count) of \(Team.maximumSize)")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if !team.members.isEmpty {
                HStack(spacing: 4) {
                    ForEach(team.members) { member in
                        PokemonArtwork(url: viewModel.pokemon(of: member)?.image.artworkURL)
                            .frame(maxWidth: 40, maxHeight: 40)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

extension TeamFormat {
    var title: LocalizedStringKey {
        switch self {
        case .doubles: "Doubles"
        case .singles: "Singles"
        }
    }
}

// MARK: - Rename

private struct RenameAlert: ViewModifier {
    @Binding var team: Team?
    let onRename: (Team, String) -> Void
    @State private var name = String.empty

    func body(content: Content) -> some View {
        content
            .alert("Rename Team", isPresented: Binding { team != nil } set: { if !$0 { team = nil } }, presenting: team) { team in
                TextField("Name", text: $name)
                Button("Cancel", role: .cancel) {}
                Button("OK") {
                    onRename(team, name)
                }
            }
            .onChange(of: team) {
                if let team {
                    name = team.name
                }
            }
    }
}

extension View {
    func renameAlert(for team: Binding<Team?>, onRename: @escaping (Team, String) -> Void) -> some View {
        modifier(RenameAlert(team: team, onRename: onRename))
    }

    /// Offers to undo the last change for a few seconds, at the bottom of the view.
    func undoBanner(
        viewModel: TeamsViewModel, onUndo: @escaping (TeamsViewModel.UndoableChange) -> Void = { _ in }
    ) -> some View {
        modifier(UndoBanner(viewModel: viewModel, onUndo: onUndo))
    }
}

// MARK: - Undo

private struct UndoBanner: ViewModifier {
    @ObservedObject var viewModel: TeamsViewModel
    let onUndo: (TeamsViewModel.UndoableChange) -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let change = viewModel.undoableChange {
                    banner(change)
                        .transition(.opacity)
                }
            }
            .animation(.default, value: viewModel.undoableChange)
            .task(id: viewModel.undoableChange?.id) {
                guard let change = viewModel.undoableChange else {
                    return
                }
                AccessibilityNotification.Announcement(change.message).post()
                // Reaching the button with VoiceOver takes longer.
                try? await Task.sleep(for: .seconds(isVoiceOverEnabled ? 30 : 6))
                if !Task.isCancelled {
                    viewModel.hideUndo()
                }
            }
    }

    private func banner(_ change: TeamsViewModel.UndoableChange) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(change.message)
                .font(.subheadline)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Undo") {
                if let change = viewModel.undo() {
                    onUndo(change)
                }
            }
            .font(.subheadline.weight(.semibold))
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 16)
        .padding(.top, dynamicTypeSize.isAccessibilitySize ? 8 : 0)
        .frame(maxWidth: 480)
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
        .accessibilityElement(children: .contain)
    }
}
