//
//  Pokemon+Evolution.swift
//  PokedexiOS
//

import CoreData

/// A Pokémon in an evolution line and how it is reached.
struct EvolutionStage: Identifiable, Equatable {
    let pokemon: Pokemon
    /// `nil` in the first Pokémon of the line.
    let previous: Pokemon?
    /// As stored, see `EvolutionMethod`.
    let method: String?
    /// Number of evolutions since the first Pokémon.
    let depth: Int

    var id: NSManagedObjectID {
        pokemon.objectID
    }
}

extension Pokemon {
    /// The whole line this Pokémon belongs to. Each one is followed by those it evolves into.
    func evolutionLine(in store: PokemonFetching) throws -> [EvolutionStage] {
        var first = self
        var visited: Set<Int16> = [id]
        while let previousID = first.previousEvolutionID,
              visited.insert(previousID).inserted,
              let previous = try store.pokemon(withIDs: [previousID]).first {
            first = previous
        }

        visited = [first.id]
        var stages: [EvolutionStage] = []

        func add(_ pokemon: Pokemon, previous: Pokemon?, method: String?, depth: Int) throws {
            stages.append(EvolutionStage(pokemon: pokemon, previous: previous, method: method, depth: depth))

            let methods = pokemon.nextEvolutionMethods
            guard !methods.isEmpty else {
                return
            }
            for next in try store.pokemon(withIDs: Array(methods.keys)) where visited.insert(next.id).inserted {
                try add(next, previous: pokemon, method: methods[next.id], depth: depth + 1)
            }
        }
        try add(first, previous: nil, method: nil, depth: 0)
        return stages
    }

    private var previousEvolutionID: Int16? {
        (evolution?.previousEvolution as? Set<PreviousEvolution>)?.first?.pokemonId
    }

    private var nextEvolutionMethods: [Int16: String] {
        let next = evolution?.nextEvolution as? Set<NextEvolution> ?? []
        return Dictionary(next.map { ($0.pokemonId, $0.method ?? .empty) }, uniquingKeysWith: { first, _ in first })
    }
}

private extension PokemonFetching {
    func pokemon(withIDs ids: [Int16]) throws -> [Pokemon] {
        let request: NSFetchRequest<Pokemon> = Pokemon.fetchRequest()
        request.predicate = NSPredicate(format: "id IN %@", ids)
        request.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
        return try fetchPokemon(request)
    }
}

/// The Pokédex stores the methods in English, like "Level 20, Daytime" or "use Fire Stone".
enum EvolutionMethod {
    static func localized(_ method: String, in bundle: Bundle = .main) -> String {
        guard let match = method.wholeMatch(of: /Level (\d+)(?:, (.+))?/), let level = Int(match.1) else {
            return text(for: method, in: bundle)
        }

        let levelText = String(
            format: bundle.localizedString(forKey: "Level %lld", value: nil, table: nil), level
        )
        guard let condition = match.2 else {
            return levelText
        }
        return "\(levelText), \(text(for: String(condition), in: bundle))"
    }

    private static func text(for key: String, in bundle: Bundle) -> String {
        bundle.localizedString(forKey: key, value: nil, table: "EvolutionMethods")
    }
}
