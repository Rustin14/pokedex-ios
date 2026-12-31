//
//  ChampionsData.swift
//  PokedexiOS
//

import Foundation

/// Everything a Pokémon Champions team can use, from `champions.json`.
/// The ids are those of Pokémon Showdown and don't change, so a saved team can refer to them.
struct ChampionsData: Decodable {
    let regulations: [ChampionsRegulation]
    let pokemon: [ChampionsPokemon]
    let items: [ChampionsItem]
    let moves: [ChampionsMove]
}

/// What can be used in ranked battles between two dates.
struct ChampionsRegulation: Decodable, Identifiable {
    let id: String
    let start, end: Date
    /// Ids of the allowed Pokémon and items. A Mega Evolution is allowed if its stone is.
    let pokemon, items: [String]
}

struct ChampionsText: Decodable {
    let english, spanish: String

    func localized(in language: PokemonLanguage = .app) -> String {
        language.text(english: english, spanish: spanish)
    }
}

/// A Pokémon, or one of its forms with other types, statistics, abilities or moves.
struct ChampionsPokemon: Decodable, Identifiable {
    let id: String
    /// Its name in the teams that Showdown imports and exports.
    let showdownName: String
    /// National number, which is the `id` of its `Pokemon`.
    let number: Int
    /// PokéAPI id of the form, or nil if it's the usual one. In regional forms it's the `id` of their `PokemonForm`.
    let formID: Int?
    let name: ChampionsText
    let type: [PokemonTypeEnum]
    let base: BasePoints
    /// The abilities are keys of `Abilities.strings`.
    let abilities: [String]
    let hiddenAbility: String?
    let image: ImageModel
    /// Ids of the moves it can learn.
    let moves: [String]
    let megas: [ChampionsMega]?
    /// Showdown names of the forms that only change its look, like the patterns of Vivillon.
    let cosmeticForms: [String]?
}

struct ChampionsMega: Decodable, Identifiable {
    let id: String
    let showdownName: String
    let formID: Int
    let name: ChampionsText
    let type: [PokemonTypeEnum]
    let base: BasePoints
    let abilities: [String]
    let image: ImageModel
    /// Id of the Mega Stone that it needs.
    let item: String
}

struct ChampionsItem: Decodable, Identifiable {
    let id: String
    let name, description: ChampionsText
    let isMegaStone: Bool
    let image: String
}

struct ChampionsMove: Decodable, Identifiable {
    enum Category: String, Decodable {
        case physical = "Physical"
        case special = "Special"
        case status = "Status"
    }

    /// Who it reaches, with the names of Showdown.
    enum Target: String, Decodable {
        case adjacentAlly, adjacentAllyOrSelf, adjacentFoe, all, allAdjacent, allAdjacentFoes, allies
        case allySide, allyTeam, any, foeSide, normal, randomNormal, scripted
        case user = "self"
    }

    let id: String
    let name, description: ChampionsText
    let type: PokemonTypeEnum
    let category: Category
    /// Nil if it does no damage or its power varies.
    let power: Int?
    /// Nil if it never misses.
    let accuracy: Int?
    let pp, priority: Int
    let target: Target
}
