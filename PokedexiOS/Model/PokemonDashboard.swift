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
    let featured: Pokemon
    let favorites: [Pokemon]
    let regions: [PokemonGroup]
    let types: [PokemonGroup]

    /// Expects the Pokémon in Pokédex order. There is no dashboard without Pokémon.
    init?(pokemon: [Pokemon], date: Date, calendar: Calendar = .current) {
        guard !pokemon.isEmpty else {
            return nil
        }

        featured = pokemon[Self.featuredIndex(on: date, count: pokemon.count, calendar: calendar)]
        favorites = pokemon.filter(\.isFavorite)

        let byRegion = Dictionary(grouping: pokemon) { $0.region ?? .empty }
        regions = byRegion
            .filter { !$0.key.isEmpty }
            .map { PokemonGroup(id: $0.key, pokemon: $0.value) }
            .sorted { ($0.pokemon.first?.id ?? .zero) < ($1.pokemon.first?.id ?? .zero) }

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
    /// The store keeps no order between the types, so they are sorted to always look the same.
    var types: [PokemonTypeEnum] {
        let names = (type as? Set<PokemonType> ?? []).compactMap(\.typeName)
        return names.compactMap(PokemonTypeEnum.init(rawValue:)).sorted { $0.rawValue < $1.rawValue }
    }
}
