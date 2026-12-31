//
//  StatisticsBuild.swift
//  PokedexiOS
//

/// The six statistics of a Pokémon. The raw value is the key of the translated name.
enum PokemonStatistic: String, CaseIterable {
    case hitPoints = "Hit Points"
    case attack = "Attack"
    case defense = "Defense"
    case specialAttack = "Special Attack"
    case specialDefense = "Special Defense"
    case speed = "Speed"

    /// `nil` for the hit points, which no nature changes.
    var natureStatistic: PokemonNature.Statistic? {
        PokemonNature.Statistic(rawValue: rawValue)
    }
}

/// What changes the statistics of a Pokémon of a given species: its level, nature, IVs and EVs.
struct StatisticsBuild {
    enum NatureChange {
        case raised
        case lowered
    }

    static let levels = 1...100
    static let maximumIV = 31
    static let maximumEV = 252
    static let maximumTotalEV = 510
    /// Fewer EVs than these never change a statistic.
    static let evStep = 4

    var nature = PokemonNature.hardy
    private(set) var level = 50
    private var ivs: [PokemonStatistic: Int] = [:]
    private var evs: [PokemonStatistic: Int] = [:]

    var remainingEVs: Int {
        Self.maximumTotalEV - evs.values.reduce(0, +)
    }

    func iv(of statistic: PokemonStatistic) -> Int {
        ivs[statistic] ?? Self.maximumIV
    }

    func ev(of statistic: PokemonStatistic) -> Int {
        evs[statistic] ?? 0
    }

    mutating func setLevel(_ value: Int) {
        level = min(max(value, Self.levels.lowerBound), Self.levels.upperBound)
    }

    mutating func setIV(_ value: Int, of statistic: PokemonStatistic) {
        ivs[statistic] = min(max(value, 0), Self.maximumIV)
    }

    /// Moves in multiples of `evStep`, except to use the last EVs: the total is not one of them.
    mutating func setEV(_ value: Int, of statistic: PokemonStatistic) {
        let available = min(Self.maximumEV, ev(of: statistic) + remainingEVs)
        guard value < available else {
            evs[statistic] = available
            return
        }
        // Rounds towards the current value, so that a step down from 6 is 4 and not 0.
        let steps = max(value, 0) + (value < ev(of: statistic) ? Self.evStep - 1 : 0)
        evs[statistic] = min(steps / Self.evStep * Self.evStep, available)
    }

    func natureChange(of statistic: PokemonStatistic) -> NatureChange? {
        nature.change(of: statistic)
    }

    /// Formula of the main games since the third generation, except Legends: Arceus.
    func value(of statistic: PokemonStatistic, base: Int) -> Int {
        value(
            of: statistic, base: base, iv: iv(of: statistic), ev: ev(of: statistic),
            percentage: nature.percentage(of: statistic)
        )
    }

    /// The value at the same level without IVs, EVs or nature.
    func unmodifiedValue(of statistic: PokemonStatistic, base: Int) -> Int {
        value(of: statistic, base: base, iv: 0, ev: 0, percentage: 100)
    }

    private func value(of statistic: PokemonStatistic, base: Int, iv: Int, ev: Int, percentage: Int) -> Int {
        // Only Shedinja has a base of 1, and its hit points never change.
        if statistic == .hitPoints, base == 1 {
            return 1
        }
        let common = (2 * base + iv + ev / Self.evStep) * level / 100
        return statistic == .hitPoints ? common + level + 10 : (common + 5) * percentage / 100
    }
}

extension PokemonNature {
    func change(of statistic: PokemonStatistic) -> StatisticsBuild.NatureChange? {
        guard let effect, let changed = statistic.natureStatistic else {
            return nil
        }
        return changed == effect.raised ? .raised : changed == effect.lowered ? .lowered : nil
    }

    func percentage(of statistic: PokemonStatistic) -> Int {
        switch change(of: statistic) {
        case .raised: 110
        case .lowered: 90
        case nil: 100
        }
    }
}

extension BaseStats {
    func value(of statistic: PokemonStatistic) -> Int {
        switch statistic {
        case .hitPoints: Int(hp)
        case .attack: Int(attack)
        case .defense: Int(defense)
        case .specialAttack: Int(spAttack)
        case .specialDefense: Int(spDefense)
        case .speed: Int(speed)
        }
    }
}

extension BasePoints {
    func value(of statistic: PokemonStatistic) -> Int {
        switch statistic {
        case .hitPoints: hp
        case .attack: attack
        case .defense: defense
        case .specialAttack: spAttack
        case .specialDefense: spDefense
        case .speed: speed
        }
    }
}
