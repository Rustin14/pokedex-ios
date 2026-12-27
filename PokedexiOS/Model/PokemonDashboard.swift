//
//  PokemonDashboard.swift
//  PokedexiOS
//

import Foundation

/// Pokémon that share a type or a region.
struct PokemonGroup: Identifiable, Hashable {
    /// Name stored in the Pokédex data. It is also the localization key of the title.
    let id: String
    let pokemon: [Pokemon]

    /// A Pokémon with two types appears in both groups.
    static func types(of pokemon: [Pokemon]) -> [PokemonGroup] {
        var byType: [PokemonTypeEnum: [Pokemon]] = [:]
        for pokemon in pokemon {
            for type in pokemon.types {
                byType[type, default: []].append(pokemon)
            }
        }
        return PokemonTypeEnum.allCases.compactMap { type in
            byType[type].map { PokemonGroup(id: type.rawValue, pokemon: $0) }
        }
    }
}

/// What the home screen shows from the Pokédex.
struct PokemonDashboard: Equatable {
    let pokemon: [Pokemon]
    let featured: Pokemon
    let favorites: [Pokemon]
    let regions: [PokemonGroup]
    let types: [PokemonGroup]

    /// Expects the Pokémon in Pokédex order. There is no dashboard without Pokémon.
    init?(pokemon: [Pokemon], date: Date, calendar: Calendar = .current) {
        guard !pokemon.isEmpty else {
            return nil
        }

        self.pokemon = pokemon
        featured = pokemon[Self.featuredIndex(on: date, count: pokemon.count, calendar: calendar)]
        favorites = pokemon.filter(\.isFavorite)

        let byRegion = Dictionary(grouping: pokemon, by: \.homeRegion)
        regions = PokemonRegion.allCases.compactMap { region in
            byRegion[region].map { PokemonGroup(id: region.rawValue, pokemon: $0) }
        }

        types = PokemonGroup.types(of: pokemon)
    }

    /// Changes every day and stays the same during the whole day.
    private static func featuredIndex(on date: Date, count: Int, calendar: Calendar) -> Int {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? .zero
        // Multiplying by a prime avoids showing consecutive Pokémon on consecutive days.
        return (day * 397) % count
    }
}

extension Pokemon {
    /// The main type goes first.
    var types: [PokemonTypeEnum] {
        PokemonTypeEnum.types(in: type)
    }
}

extension Pokemon {
    /// In the order in which they were introduced.
    var regionalForms: [PokemonForm] {
        (forms as? Set<PokemonForm> ?? []).sorted { $0.id < $1.id }
    }
}

extension PokemonForm {
    /// The main type goes first.
    var types: [PokemonTypeEnum] {
        PokemonTypeEnum.types(in: type)
    }
}

private extension PokemonTypeEnum {
    static func types(in relationship: NSOrderedSet?) -> [PokemonTypeEnum] {
        let names = (relationship?.array as? [PokemonType] ?? []).compactMap(\.typeName)
        return names.compactMap(PokemonTypeEnum.init(rawValue:))
    }
}
