//
//  TeamTests.swift
//  PokedexiOSTests
//

import CoreData
import Testing
@testable import PokedexiOS

/// Uses the bundled data of Pokémon Champions and a store in memory.
@MainActor
struct TeamTests {
    private let container: NSPersistentContainer
    private let viewModel: TeamsViewModel

    private var context: NSManagedObjectContext { container.viewContext }

    init() async throws {
        container = NSPersistentContainer(
            name: "PokemonDataModel",
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
        container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: URL(filePath: "/dev/null"))]
        container.loadPersistentStores { _, error in
            #expect(error == nil)
        }
        viewModel = TeamsViewModel(store: container.viewContext, pokedex: container.viewContext)
        await viewModel.load()
    }

    // MARK: Teams

    @Test func aNewTeamIsEmptyAndNumbered() throws {
        let first = try #require(viewModel.createTeam())
        let second = try #require(viewModel.createTeam())

        #expect(first.members.isEmpty)
        #expect(first.format == .doubles)
        #expect(first.regulation == "M-D")
        #expect(first.name.hasSuffix(" 1"))
        #expect(second.name.hasSuffix(" 2"))

        // The number of a deleted team is free again.
        viewModel.delete(first)
        #expect(viewModel.createTeam()?.name == first.name)
    }

    @Test func everythingIsSaved() throws {
        var team = Team(name: "Rain", regulation: "M-D")
        team.format = .singles
        team.replicaCode = "ABC123"
        var member = TeamMember(pokemonID: "garchomp", ability: "Rough Skin", item: "garchompite")
        member.moves = ["earthquake", nil, "rockslide", "protect"]
        member.nature = .jolly
        member.points = [.hitPoints: 1, .attack: 32, .defense: 2, .specialAttack: 3, .specialDefense: 4, .speed: 31]
        team.members = [TeamMember(pokemonID: "rotomwash"), member]

        try context.save(team, order: nil)
        context.reset()

        #expect(try context.teams() == [team])
    }

    @Test func aTeamIsRenamedAndChangesItsFormat() throws {
        let team = try #require(viewModel.createTeam())

        viewModel.rename(team, to: "  Sun ")
        viewModel.setFormat(.singles, of: try current(team))
        viewModel.rename(try current(team), to: "   ")

        #expect(try current(team).name == "Sun")
        #expect(try current(team).format == .singles)
        #expect(try current(team).created == team.created)
        #expect(try current(team).modified > team.modified)
        #expect(try context.teams() == viewModel.teams)
    }

    @Test func aCopyGoesAfterTheOriginalAndIsIndependent() throws {
        let team = try makeTeam("garchomp", "rotomwash")
        let last = try #require(viewModel.createTeam())

        let copy = try #require(viewModel.duplicate(team))
        let secondCopy = try #require(viewModel.duplicate(team))
        #expect(viewModel.teams.map(\.id) == [team.id, secondCopy.id, copy.id, last.id])
        #expect(copy.members == team.members)
        #expect(Set(viewModel.teams.map(\.name)).count == 4)

        viewModel.removeMember(at: 0, of: copy)
        #expect(try current(team).members.count == 2)
    }

    @Test func theOrderOfTheTeamsIsSaved() throws {
        let teams = try (0..<3).map { _ in try #require(viewModel.createTeam()) }

        viewModel.moveTeams(from: [2], to: 0)

        #expect(try context.teams().map(\.id) == [teams[2], teams[0], teams[1]].map(\.id))
    }

    @Test func aDeletedTeamComesBackToItsPlace() throws {
        let team = try makeTeam("garchomp")
        let last = try #require(viewModel.createTeam())

        viewModel.delete(team)
        #expect(viewModel.teams.map(\.id) == [last.id])
        #expect(try context.count(for: SavedTeamMember.fetchRequest()) == 0)

        viewModel.undo()
        #expect(viewModel.teams.map(\.id) == [team.id, last.id])
        #expect(viewModel.teams.first == team)
        #expect(viewModel.undoableChange == nil)
    }

    // MARK: Members

    @Test func aMemberStartsWithNothingChosen() throws {
        let member = try #require(try makeTeam("garchomp").members.first)

        #expect(member.ability == "Sand Veil")
        #expect(member.item == nil)
        #expect(member.moves == [nil, nil, nil, nil])
        #expect(member.nature == .hardy)
        #expect(member.points.isEmpty)
    }

    @Test func aTeamHasUpToSix() throws {
        let six = ["garchomp", "rotomwash", "incineroar", "gardevoir", "primarina", "kingambit"]
        let team = try makeTeam("garchomp", "rotomwash", "incineroar", "gardevoir", "primarina", "kingambit", "dragonite")

        #expect(team.members.map(\.pokemonID) == six)
    }

    @Test func aPokemonIsNotRepeatedInAnotherForm() throws {
        let team = try makeTeam("rotomwash", "rotomheat", "rotomwash", "garchomp")

        #expect(team.members.map(\.pokemonID) == ["rotomwash", "garchomp"])
        #expect(viewModel.takenNumbers(in: team) == [479, 445])
        #expect(viewModel.takenNumbers(in: team, replacing: 0) == [445])

        viewModel.replaceMember(at: 0, of: team, with: try pokemon("rotomheat"))
        #expect(try current(team).members.map(\.pokemonID) == ["rotomheat", "garchomp"])
        viewModel.replaceMember(at: 0, of: try current(team), with: try pokemon("garchomp"))
        #expect(try current(team).members.map(\.pokemonID) == ["rotomheat", "garchomp"])
    }

    @Test func replacingAndRemovingCanBeUndone() throws {
        var team = try makeTeam("garchomp", "incineroar")
        team.members[0].item = "choicescarf"
        team.members[0].points = [.speed: 32]
        try context.save(team, order: nil)

        viewModel.replaceMember(at: 0, of: team, with: try pokemon("dragonite"))
        #expect(try current(team).members[0].item == nil)
        #expect(viewModel.undo()?.position == 0)
        #expect(try current(team) == team)

        viewModel.removeMember(at: 0, of: team)
        #expect(try current(team).members.map(\.pokemonID) == ["incineroar"])
        viewModel.undo()
        #expect(try context.teams() == [team])
    }

    /// Otherwise, undoing would also lose what was done later.
    @Test func onlyTheLastChangeCanBeUndone() throws {
        let team = try makeTeam("garchomp")
        viewModel.removeMember(at: 0, of: team)
        viewModel.rename(try current(team), to: "Sun")

        #expect(viewModel.undoableChange == nil)
        #expect(viewModel.undo() == nil)
        #expect(try current(team).name == "Sun")
    }

    @Test func theSystemCanUndo() throws {
        let undoManager = UndoManager()
        viewModel.use(undoManager)
        let team = try makeTeam("garchomp")

        viewModel.removeMember(at: 0, of: team)
        // The message on screen lasts less.
        viewModel.hideUndo()
        #expect(undoManager.canUndo)
        undoManager.undo()

        #expect(try current(team) == team)
        #expect(!undoManager.canUndo)
    }

    @Test func membersAreSorted() throws {
        let team = try makeTeam("garchomp", "incineroar", "gardevoir")

        viewModel.moveMembers(of: team, from: [0], to: 3)

        #expect(try context.teams().first?.members.map(\.pokemonID) == ["incineroar", "gardevoir", "garchomp"])
    }

    @Test func anUnknownPokemonStaysInTheTeam() async throws {
        var team = Team(name: "Old", regulation: "M-D")
        team.members = [TeamMember(pokemonID: "missingno"), TeamMember(pokemonID: "garchomp")]
        try context.save(team, order: nil)
        await viewModel.load()

        #expect(viewModel.teams == [team])
        #expect(viewModel.pokemon(of: team.members[0]) == nil)

        viewModel.replaceMember(at: 0, of: team, with: try pokemon("incineroar"))
        #expect(try current(team).members.map(\.pokemonID) == ["incineroar", "garchomp"])
        viewModel.undo()
        viewModel.removeMember(at: 0, of: try current(team))
        #expect(try current(team).members.map(\.pokemonID) == ["garchomp"])
    }

    @Test func onlyThePokemonOfTheRegulationCanBeChosen() throws {
        let team = try #require(viewModel.createTeam())
        let allowed = viewModel.allowedPokemon(for: team)

        #expect(allowed.count == 287)
        #expect(allowed.map(\.number) == allowed.map(\.number).sorted())
        #expect(allowed.filter { $0.matchesNameOrNumber("479") }.count == 6)
        #expect(allowed.filter { $0.matchesNameOrNumber("lavado") }.map(\.id) == ["rotomwash"])
        #expect(viewModel.allowedPokemon(for: Team(name: "Old", regulation: "?")).isEmpty)
    }

    // MARK: Saving

    @Test func anImportNeverChangesTheTeams() throws {
        let team = try makeTeam("garchomp", "arcaninehisui")
        let models: [PokemonModel] = try load("pokedex.json")

        try PokemonDataImporter(context: context).importPokemonData(models)
        try PokemonDataImporter(context: context).importPokemonData(models)
        context.reset()

        #expect(try context.teams() == [team])
        #expect(viewModel.pokedexEntry(of: try pokemon("arcaninehisui"))?.id == 59)
    }

    @Test func aFailedSaveLeavesTheTeamAsItWas() async throws {
        let team = Team(name: "Rain", regulation: "M-D")
        let viewModel = TeamsViewModel(store: FailingTeamStore(saved: [team]), pokedex: context)
        await viewModel.load()

        viewModel.add(try pokemon("garchomp"), to: team)
        #expect(viewModel.showSaveError)
        #expect(viewModel.teams == [team])

        viewModel.delete(team)
        #expect(viewModel.teams == [team])
        #expect(viewModel.undoableChange == nil)
        #expect(viewModel.createTeam() == nil)
    }

    // MARK: Statistics

    @Test func statisticsUseTheFormulaOfChampions() throws {
        let garchomp = try pokemon("garchomp")
        var member = TeamMember(garchomp)
        #expect(member.value(of: .hitPoints, base: garchomp.base) == 183)
        #expect(member.value(of: .attack, base: garchomp.base) == 150)

        member.nature = .jolly
        member.points = [.hitPoints: 2, .attack: 32, .speed: 32]
        #expect(member.value(of: .hitPoints, base: garchomp.base) == 185)
        #expect(member.value(of: .attack, base: garchomp.base) == 182)
        // (102 + 32 + 20) × 1.1 = 169.4 and (80 + 20) × 0.9 = 90
        #expect(member.value(of: .speed, base: garchomp.base) == 169)
        #expect(member.value(of: .specialAttack, base: garchomp.base) == 90)
    }

    // MARK: Helpers

    private func pokemon(_ id: String) throws -> ChampionsPokemon {
        try #require(viewModel.pokemon(of: TeamMember(pokemonID: id)))
    }

    private func current(_ team: Team) throws -> Team {
        try #require(viewModel.team(team.id))
    }

    private func makeTeam(_ ids: String...) throws -> Team {
        let team = try #require(viewModel.createTeam())
        for id in ids {
            viewModel.add(try pokemon(id), to: try current(team))
        }
        return try current(team)
    }
}

private struct FailingTeamStore: TeamStoring {
    let saved: [Team]

    func teams() throws -> [Team] { saved }
    func save(_ team: Team, order: [UUID]?) throws { throw CocoaError(.fileWriteOutOfSpace) }
    func saveOrder(_ order: [UUID]) throws { throw CocoaError(.fileWriteOutOfSpace) }
    func deleteTeam(_ id: UUID) throws { throw CocoaError(.fileWriteOutOfSpace) }
}
