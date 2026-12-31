//
//  Pokemon+Profile.swift
//  PokedexiOS
//

import Foundation

struct PokemonAbility: Hashable {
    let name: String
    let description: String
    let isHidden: Bool
}

extension PokemonAbility {
    /// The key is its English name.
    init(key: String, isHidden: Bool, in bundle: Bundle = .main) {
        name = bundle.localizedString(forKey: key, value: nil, table: "Abilities")
        description = bundle.localizedString(forKey: key, value: nil, table: "AbilityDescriptions")
        self.isHidden = isHidden
    }
}

extension Pokemon {
    /// The hidden ability goes last. The others have no stored order, so they are sorted by name.
    func localizedAbilities(in bundle: Bundle = .main) -> [PokemonAbility] {
        let abilities = ability as? Set<Ability> ?? []
        return abilities
            .map { ability in
                PokemonAbility(key: ability.abilityName ?? .empty, isHidden: ability.isHidden == "true", in: bundle)
            }
            .sorted { first, second in
                first.isHidden == second.isHidden
                    ? first.name.localizedStandardCompare(second.name) == .orderedAscending
                    : second.isHidden
            }
    }

    func localizedHeight(locale: Locale = .autoupdatingCurrent) -> String? {
        height.map { Self.measure($0, unit: UnitLength.meters, locale: locale) }
    }

    func localizedWeight(locale: Locale = .autoupdatingCurrent) -> String? {
        weight.map { Self.measure($0, unit: UnitMass.kilograms, locale: locale) }
    }

    /// The measures are stored as text with a decimal point, like "0.7 m".
    private static func measure<U: Dimension>(_ text: String, unit: U, locale: Locale) -> String {
        guard let value = text.split(separator: " ").first.flatMap({ Double($0) }) else {
            return text
        }
        return Measurement(value: value, unit: unit).formatted(
            .measurement(
                width: .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(0...2))
            )
            .locale(locale)
        )
    }
}
