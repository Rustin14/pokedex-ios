//
//  Team.swift
//  PokedexiOS
//

import Foundation

/// The raw value is what gets saved.
enum TeamFormat: String, CaseIterable {
    case doubles
    case singles
}

/// Pokémon chosen to battle together in Pokémon Champions. It only has ids of `ChampionsData`.
struct Team: Hashable, Identifiable {
    static let maximumSize = 6

    let id: UUID
    var name: String
    var format = TeamFormat.doubles
    /// Id of a `ChampionsRegulation`.
    var regulation: String
    var members: [TeamMember] = []
    let created: Date
    var modified: Date
    /// Code that Pokémon Champions gives to share a team.
    var replicaCode: String?

    init(id: UUID = UUID(), name: String, regulation: String, created: Date = .now) {
        self.id = id
        self.name = name
        self.regulation = regulation
        self.created = created
        modified = created
    }
}

/// A Pokémon of a team and what it carries.
struct TeamMember: Hashable, Identifiable {
    static let moveCount = 4

    /// Id of a `ChampionsPokemon`, which may no longer exist in the current data.
    let pokemonID: String
    /// Key of `Abilities.strings`.
    var ability: String?
    var item: String?
    /// One id for each place, or `nil` if it's empty.
    var moves: [String?] = Array(repeating: nil, count: moveCount)
    var nature = PokemonNature.hardy
    var points: [PokemonStatistic: Int] = [:]

    /// A team can't have the same Pokémon twice.
    var id: String { pokemonID }

    /// Value in Pokémon Champions, where every battle is at level 50 and there are no IVs.
    func value(of statistic: PokemonStatistic, base: BasePoints) -> Int {
        let common = base.value(of: statistic) + (points[statistic] ?? 0)
        return statistic == .hitPoints ? common + 75 : (common + 20) * nature.percentage(of: statistic) / 100
    }
}

extension TeamMember {
    /// With nothing chosen except for its first ability.
    init(_ pokemon: ChampionsPokemon) {
        self.init(pokemonID: pokemon.id, ability: pokemon.abilities.first)
    }
}
