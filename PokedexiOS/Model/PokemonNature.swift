//
//  PokemonNature.swift
//  PokedexiOS
//

/// Natures of the main games. The raw value is the key of the translated name.
enum PokemonNature: String, CaseIterable {
    case lonely = "Lonely", adamant = "Adamant", naughty = "Naughty", brave = "Brave"
    case bold = "Bold", impish = "Impish", lax = "Lax", relaxed = "Relaxed"
    case modest = "Modest", mild = "Mild", rash = "Rash", quiet = "Quiet"
    case calm = "Calm", gentle = "Gentle", careful = "Careful", sassy = "Sassy"
    case timid = "Timid", hasty = "Hasty", jolly = "Jolly", naive = "Naive"
    case hardy = "Hardy", docile = "Docile", bashful = "Bashful", quirky = "Quirky", serious = "Serious"

    /// Statistics that a nature can change. No nature changes the hit points.
    enum Statistic: String, CaseIterable {
        case attack = "Attack"
        case defense = "Defense"
        case specialAttack = "Special Attack"
        case specialDefense = "Special Defense"
        case speed = "Speed"
    }

    /// The statistics that change by 10%, or `nil` for the natures that don't change any.
    var effect: (raised: Statistic, lowered: Statistic)? {
        switch self {
        case .lonely: (.attack, .defense)
        case .adamant: (.attack, .specialAttack)
        case .naughty: (.attack, .specialDefense)
        case .brave: (.attack, .speed)
        case .bold: (.defense, .attack)
        case .impish: (.defense, .specialAttack)
        case .lax: (.defense, .specialDefense)
        case .relaxed: (.defense, .speed)
        case .modest: (.specialAttack, .attack)
        case .mild: (.specialAttack, .defense)
        case .rash: (.specialAttack, .specialDefense)
        case .quiet: (.specialAttack, .speed)
        case .calm: (.specialDefense, .attack)
        case .gentle: (.specialDefense, .defense)
        case .careful: (.specialDefense, .specialAttack)
        case .sassy: (.specialDefense, .speed)
        case .timid: (.speed, .attack)
        case .hasty: (.speed, .defense)
        case .jolly: (.speed, .specialAttack)
        case .naive: (.speed, .specialDefense)
        case .hardy, .docile, .bashful, .quirky, .serious: nil
        }
    }

    /// The natures that raise a statistic, or the ones that don't change any if it is `nil`.
    static func natures(raising statistic: Statistic?) -> [PokemonNature] {
        allCases.filter { $0.effect?.raised == statistic }
    }
}
