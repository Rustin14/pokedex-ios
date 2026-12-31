//
//  TeamStoring.swift
//  PokedexiOS
//

import CoreData

/// The teams of the user. An import never changes them.
/// Every change is saved right away. If it can't be saved, the teams stay as they were.
protocol TeamStoring {
    /// In the order chosen by the user.
    func teams() throws -> [Team]
    /// Adds the team at the end, or replaces the one with the same id. The ids of `order` sort all of them.
    func save(_ team: Team, order: [UUID]?) throws
    func saveOrder(_ order: [UUID]) throws
    func deleteTeam(_ id: UUID) throws
}

extension NSManagedObjectContext: TeamStoring {
    func teams() throws -> [Team] {
        try savedTeams().compactMap(Team.init)
    }

    func save(_ team: Team, order: [UUID]?) throws {
        let all = try savedTeams()
        let saved: SavedTeam
        if let existing = all.first(where: { $0.id == team.id }) {
            saved = existing
        } else {
            saved = SavedTeam(context: self)
            saved.id = team.id
            saved.order = (all.last?.order ?? -1) + 1
        }
        saved.name = team.name
        saved.format = team.format.rawValue
        saved.regulation = team.regulation
        saved.replicaCode = team.replicaCode
        saved.created = team.created
        saved.modified = team.modified

        for case let member as SavedTeamMember in saved.members ?? [] {
            delete(member)
        }
        saved.members = NSSet(array: team.members.enumerated().map { position, member in
            let savedMember = SavedTeamMember(context: self)
            savedMember.position = Int16(position)
            savedMember.update(from: member)
            return savedMember
        })

        if let order {
            sort(all + [saved], by: order)
        }
        try saveOrRollback()
    }

    func saveOrder(_ order: [UUID]) throws {
        sort(try savedTeams(), by: order)
        try saveOrRollback()
    }

    func deleteTeam(_ id: UUID) throws {
        try savedTeams().filter { $0.id == id }.forEach(delete)
        try saveOrRollback()
    }

    private func savedTeams() throws -> [SavedTeam] {
        let request: NSFetchRequest<SavedTeam> = SavedTeam.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "order", ascending: true), NSSortDescriptor(key: "created", ascending: true)
        ]
        request.relationshipKeyPathsForPrefetching = ["members"]
        return try fetch(request)
    }

    private func sort(_ teams: [SavedTeam], by order: [UUID]) {
        for team in teams {
            if let position = order.firstIndex(where: { $0 == team.id }) {
                team.order = Int32(position)
            }
        }
    }
}

private extension Team {
    init?(_ saved: SavedTeam) {
        guard let id = saved.id else {
            return nil
        }
        self.init(
            id: id, name: saved.name ?? .empty, regulation: saved.regulation ?? .empty, created: saved.created ?? .now
        )
        format = saved.format.flatMap(TeamFormat.init) ?? .doubles
        modified = saved.modified ?? created
        replicaCode = saved.replicaCode
        members = (saved.members as? Set<SavedTeamMember> ?? [])
            .sorted { $0.position < $1.position }
            .map(TeamMember.init)
    }
}

private extension TeamMember {
    init(_ saved: SavedTeamMember) {
        self.init(
            pokemonID: saved.pokemonID ?? .empty,
            ability: saved.ability,
            item: saved.item,
            moves: [saved.move1, saved.move2, saved.move3, saved.move4],
            nature: saved.nature.flatMap(PokemonNature.init) ?? .hardy,
            points: [
                .hitPoints: Int(saved.hpPoints), .attack: Int(saved.attackPoints), .defense: Int(saved.defensePoints),
                .specialAttack: Int(saved.spAttackPoints), .specialDefense: Int(saved.spDefensePoints),
                .speed: Int(saved.speedPoints)
            ].filter { $0.value != 0 }
        )
    }
}

private extension SavedTeamMember {
    func update(from member: TeamMember) {
        pokemonID = member.pokemonID
        ability = member.ability
        item = member.item
        move1 = member.moves[0]
        move2 = member.moves[1]
        move3 = member.moves[2]
        move4 = member.moves[3]
        nature = member.nature.rawValue
        hpPoints = Int16(member.points[.hitPoints] ?? 0)
        attackPoints = Int16(member.points[.attack] ?? 0)
        defensePoints = Int16(member.points[.defense] ?? 0)
        spAttackPoints = Int16(member.points[.specialAttack] ?? 0)
        spDefensePoints = Int16(member.points[.specialDefense] ?? 0)
        speedPoints = Int16(member.points[.speed] ?? 0)
    }
}
