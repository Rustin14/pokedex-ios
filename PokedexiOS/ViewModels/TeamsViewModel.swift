//
//  TeamsViewModel.swift
//  PokedexiOS
//

import Combine
import CoreData
import os

/// The teams of the user and what they can have. Every change is saved right away.
@MainActor
final class TeamsViewModel: ObservableObject {
    enum State {
        case loading
        case failed
        case loaded
    }

    /// The last change, if it can be undone: the team as it was before.
    struct UndoableChange: Equatable, Identifiable {
        let id = UUID()
        let message: String
        let team: Team
        let order: [UUID]
        /// Position of the member that changed, or `nil` if the whole team was deleted.
        let position: Int?
    }

    // MARK: Published Properties
    @Published private(set) var state: State = .loading
    @Published private(set) var teams: [Team] = []
    @Published private(set) var undoableChange: UndoableChange?
    @Published var showSaveError: Bool = false

    // MARK: Properties
    private var champions: ChampionsData?
    private var pokemonByID: [String: ChampionsPokemon] = [:]
    /// The one of the system, for shaking the device and the gestures of three fingers.
    private weak var undoManager: UndoManager?
    private let logger = Logger(subsystem: "PokedexiOS", category: "Teams")

    // MARK: Dependencies
    private let data: ChampionsDataProviding
    private let store: TeamStoring
    private let pokedex: PokemonFetching

    // MARK: Initializer
    init(
        data: ChampionsDataProviding = ChampionsDataStore(),
        store: TeamStoring = CoreDataStack.shared.context,
        pokedex: PokemonFetching = CoreDataStack.shared.context
    ) {
        self.data = data
        self.store = store
        self.pokedex = pokedex
    }

    // MARK: Reading
    /// Reads the teams again if they were already loaded, because another window can change them.
    func load() async {
        do {
            if champions == nil {
                let champions = try await data.data()
                pokemonByID = Dictionary(champions.pokemon.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                self.champions = champions
            }
            teams = try store.teams()
            state = .loaded
        } catch {
            logger.error("Reading the teams failed: \(error.localizedDescription)")
            if state != .loaded {
                state = .failed
            }
        }
    }

    func retry() async {
        state = .loading
        await load()
    }

    func team(_ id: UUID) -> Team? {
        teams.first { $0.id == id }
    }

    /// `nil` if the current data no longer has it.
    func pokemon(of member: TeamMember) -> ChampionsPokemon? {
        pokemonByID[member.pokemonID]
    }

    /// What the regulation of the team allows, in the order of the Pokédex.
    func allowedPokemon(for team: Team) -> [ChampionsPokemon] {
        guard let champions,
              let regulation = champions.regulations.first(where: { $0.id == team.regulation }) else {
            return []
        }
        let allowed = Set(regulation.pokemon)
        return champions.pokemon
            .filter { allowed.contains($0.id) }
            .sorted { ($0.number, $0.formID ?? 0) < ($1.number, $1.formID ?? 0) }
    }

    /// National numbers that can't be chosen. The one at `position` is about to be replaced, so it doesn't count.
    func takenNumbers(in team: Team, replacing position: Int? = nil) -> Set<Int> {
        Set(team.members.enumerated().compactMap { index, member in
            index == position ? nil : pokemon(of: member)?.number
        })
    }

    func favoriteNumbers() -> Set<Int> {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: .fetchByFavorites)
        do {
            return Set(try pokedex.fetchPokemon(request).map { Int($0.id) })
        } catch {
            logger.error("Reading the favorites failed: \(error.localizedDescription)")
            return []
        }
    }

    /// `nil` while the Pokédex has not been imported.
    func pokedexEntry(of pokemon: ChampionsPokemon) -> Pokemon? {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: "id == %d", pokemon.number)
        return try? pokedex.fetchPokemon(request).first
    }

    // MARK: Teams
    /// Returns the new team, or `nil` if it couldn't be saved.
    func createTeam() -> Team? {
        let now = Date.now
        // Between two regulations, the last one.
        let regulations = champions?.regulations ?? []
        guard let regulation = regulations.first(where: { $0.start <= now && now <= $0.end }) ?? regulations.last else {
            return nil
        }
        let names = Set(teams.map(\.name))
        var number = 1
        while names.contains(String(localized: "Team \(number)")) {
            number += 1
        }
        let team = Team(name: String(localized: "Team \(number)"), regulation: regulation.id)
        return add(team, at: teams.count) ? team : nil
    }

    /// The copy goes after the original.
    func duplicate(_ team: Team) -> Team? {
        guard let index = teams.firstIndex(where: { $0.id == team.id }) else {
            return nil
        }
        let names = Set(teams.map(\.name))
        var name = String(localized: "\(team.name) copy")
        var number = 2
        while names.contains(name) {
            name = String(localized: "\(team.name) copy \(number)")
            number += 1
        }
        var copy = Team(name: name, regulation: team.regulation)
        copy.format = team.format
        copy.members = team.members
        return add(copy, at: index + 1) ? copy : nil
    }

    private func add(_ team: Team, at index: Int) -> Bool {
        var teams = teams
        teams.insert(team, at: index)
        return save { try store.save(team, order: teams.map(\.id)) }
    }

    /// Ignores a blank name.
    func rename(_ team: Team, to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty {
            update(team) { $0.name = name }
        }
    }

    func setFormat(_ format: TeamFormat, of team: Team) {
        update(team) { $0.format = format }
    }

    func moveTeams(from source: IndexSet, to destination: Int) {
        var teams = teams
        teams.move(fromOffsets: source, toOffset: destination)
        save { try store.saveOrder(teams.map(\.id)) }
    }

    func delete(_ team: Team) {
        let order = teams.map(\.id)
        if save({ try store.deleteTeam(team.id) }) {
            offerUndo(String(localized: "Deleted “\(team.name)”"), team: team, order: order, position: nil)
        }
    }

    // MARK: Members
    func add(_ pokemon: ChampionsPokemon, to team: Team) {
        guard team.members.count < Team.maximumSize, !takenNumbers(in: team).contains(pokemon.number) else {
            return
        }
        update(team) { $0.members.append(TeamMember(pokemon)) }
    }

    /// The new one starts with nothing chosen.
    func replaceMember(at position: Int, of team: Team, with pokemon: ChampionsPokemon) {
        guard team.members.indices.contains(position), team.members[position].pokemonID != pokemon.id,
              !takenNumbers(in: team, replacing: position).contains(pokemon.number) else {
            return
        }
        let previous = name(of: team.members[position])
        if update(team, { $0.members[position] = TeamMember(pokemon) }) {
            let message = String(localized: "Replaced \(previous) with \(pokemon.name.localized())")
            offerUndo(message, team: team, position: position)
        }
    }

    func removeMember(at position: Int, of team: Team) {
        guard team.members.indices.contains(position) else {
            return
        }
        let removed = name(of: team.members[position])
        if update(team, { $0.members.remove(at: position) }) {
            offerUndo(String(localized: "Removed \(removed)"), team: team, position: position)
        }
    }

    func moveMembers(of team: Team, from source: IndexSet, to destination: Int) {
        update(team) { $0.members.move(fromOffsets: source, toOffset: destination) }
    }

    private func name(of member: TeamMember) -> String {
        pokemon(of: member)?.name.localized() ?? member.pokemonID
    }

    // MARK: Undo
    func use(_ undoManager: UndoManager?) {
        self.undoManager = undoManager
    }

    /// The change can still be undone with the system gestures.
    @discardableResult
    func undo() -> UndoableChange? {
        guard let change = lastChange, save({ try store.save(change.team, order: change.order) }) else {
            return nil
        }
        return change
    }

    /// Stops offering it on screen.
    func hideUndo() {
        undoableChange = nil
    }

    private var lastChange: UndoableChange?

    private func offerUndo(_ message: String, team: Team, order: [UUID]? = nil, position: Int?) {
        let change = UndoableChange(message: message, team: team, order: order ?? teams.map(\.id), position: position)
        lastChange = change
        undoableChange = change
        undoManager?.registerUndo(withTarget: self) { target in
            MainActor.assumeIsolated {
                _ = target.undo()
            }
        }
        undoManager?.setActionName(message)
    }

    // MARK: Saving
    @discardableResult
    private func update(_ team: Team, _ change: (inout Team) -> Void) -> Bool {
        var changed = team
        change(&changed)
        guard changed != team else {
            return false
        }
        changed.modified = .now
        return save { try store.save(changed, order: nil) }
    }

    /// Only the last change can be undone, because undoing restores the whole team.
    @discardableResult
    private func save(_ operation: () throws -> Void) -> Bool {
        do {
            try operation()
            teams = try store.teams()
        } catch {
            logger.error("Saving a team failed: \(error.localizedDescription)")
            showSaveError = true
            return false
        }
        lastChange = nil
        undoableChange = nil
        undoManager?.removeAllActions(withTarget: self)
        return true
    }
}
