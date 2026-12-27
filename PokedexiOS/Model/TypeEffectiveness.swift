//
//  TypeEffectiveness.swift
//  PokedexiOS
//

/// Types that deal or take the same damage.
struct TypeMatchup: Equatable {
    let multiplier: Double
    let types: [PokemonTypeEnum]

    static func symbol(for multiplier: Double) -> String {
        switch multiplier {
        case 0.5: "×½"
        case 0.25: "×¼"
        default: "×\(multiplier.formatted())"
        }
    }
}

/// Type chart of the main games since the sixth generation.
extension PokemonTypeEnum {
    /// Damage of the moves of this type against a Pokémon with one or two types.
    func damageMultiplier(against defenders: [PokemonTypeEnum]) -> Double {
        let chart = attackChart
        return defenders.reduce(1) { multiplier, defender in
            if chart.none.contains(defender) {
                return 0
            } else if chart.double.contains(defender) {
                return multiplier * 2
            } else if chart.half.contains(defender) {
                return multiplier / 2
            }
            return multiplier
        }
    }

    /// Types to which the moves of this type don't deal normal damage, from most to least damage.
    var attackMatchups: [TypeMatchup] {
        Self.matchups { damageMultiplier(against: [$0]) }
    }

    /// Types that don't deal normal damage to a Pokémon with one or two types, from most to least damage.
    static func defenseMatchups(of defenders: [PokemonTypeEnum]) -> [TypeMatchup] {
        matchups { $0.damageMultiplier(against: defenders) }
    }

    /// Types to which a Pokémon with one or two types deals double damage with moves of its own types.
    static func strengths(of attackers: [PokemonTypeEnum]) -> [PokemonTypeEnum] {
        allCases.filter { defender in
            attackers.contains { $0.damageMultiplier(against: [defender]) > 1 }
        }
    }

    /// Types that deal more damage than normal to a Pokémon with one or two types, from most to least damage.
    static func weaknesses(of defenders: [PokemonTypeEnum]) -> [TypeMatchup] {
        defenseMatchups(of: defenders).filter { $0.multiplier > 1 }
    }

    private static func matchups(multiplier: (PokemonTypeEnum) -> Double) -> [TypeMatchup] {
        Dictionary(grouping: allCases, by: multiplier)
            .filter { $0.key != 1 }
            .sorted { $0.key > $1.key }
            .map { TypeMatchup(multiplier: $0.key, types: $0.value) }
    }

    private var attackChart: (double: [PokemonTypeEnum], half: [PokemonTypeEnum], none: [PokemonTypeEnum]) {
        switch self {
        case .bug:
            ([.dark, .grass, .psychic], [.fairy, .fighting, .fire, .flying, .ghost, .poison, .steel], [])
        case .dark:
            ([.ghost, .psychic], [.dark, .fairy, .fighting], [])
        case .dragon:
            ([.dragon], [.steel], [.fairy])
        case .electric:
            ([.flying, .water], [.dragon, .electric, .grass], [.ground])
        case .fairy:
            ([.dark, .dragon, .fighting], [.fire, .poison, .steel], [])
        case .fighting:
            ([.dark, .ice, .normal, .rock, .steel], [.bug, .fairy, .flying, .poison, .psychic], [.ghost])
        case .fire:
            ([.bug, .grass, .ice, .steel], [.dragon, .fire, .rock, .water], [])
        case .flying:
            ([.bug, .fighting, .grass], [.electric, .rock, .steel], [])
        case .ghost:
            ([.ghost, .psychic], [.dark], [.normal])
        case .grass:
            ([.ground, .rock, .water], [.bug, .dragon, .fire, .flying, .grass, .poison, .steel], [])
        case .ground:
            ([.electric, .fire, .poison, .rock, .steel], [.bug, .grass], [.flying])
        case .ice:
            ([.dragon, .flying, .grass, .ground], [.fire, .ice, .steel, .water], [])
        case .normal:
            ([], [.rock, .steel], [.ghost])
        case .poison:
            ([.fairy, .grass], [.ghost, .ground, .poison, .rock], [.steel])
        case .psychic:
            ([.fighting, .poison], [.psychic, .steel], [.dark])
        case .rock:
            ([.bug, .fire, .flying, .ice], [.fighting, .ground, .steel], [])
        case .steel:
            ([.fairy, .ice, .rock], [.electric, .fire, .steel, .water], [])
        case .water:
            ([.fire, .ground, .rock], [.dragon, .grass, .water], [])
        }
    }
}
