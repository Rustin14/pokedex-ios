//
//  TypeEffectivenessTests.swift
//  PokedexiOSTests
//

import Testing
@testable import PokedexiOS

@MainActor
struct TypeEffectivenessTests {
    @Test func attackSeparatesTheDamageDealt() {
        #expect(PokemonTypeEnum.electric.attackMatchups == [
            TypeMatchup(multiplier: 2, types: [.flying, .water]),
            TypeMatchup(multiplier: 0.5, types: [.dragon, .electric, .grass]),
            TypeMatchup(multiplier: 0, types: [.ground])
        ])
    }

    @Test func defenseSeparatesTheDamageTaken() {
        #expect(PokemonTypeEnum.defenseMatchups(of: [.steel]) == [
            TypeMatchup(multiplier: 2, types: [.fighting, .fire, .ground]),
            TypeMatchup(multiplier: 0.5, types: [
                .bug, .dragon, .fairy, .flying, .grass, .ice, .normal, .psychic, .rock, .steel
            ]),
            TypeMatchup(multiplier: 0, types: [.poison])
        ])
    }

    @Test func twoTypesMultiplyTheirDamage() {
        // Charizard, with a type that cancels out (ice) and one that stacks (rock).
        #expect(PokemonTypeEnum.defenseMatchups(of: [.fire, .flying]) == [
            TypeMatchup(multiplier: 4, types: [.rock]),
            TypeMatchup(multiplier: 2, types: [.electric, .water]),
            TypeMatchup(multiplier: 0.5, types: [.fairy, .fighting, .fire, .steel]),
            TypeMatchup(multiplier: 0.25, types: [.bug, .grass]),
            TypeMatchup(multiplier: 0, types: [.ground])
        ])
    }

    @Test func anImmunityPrevailsOverAWeakness() {
        #expect(PokemonTypeEnum.ground.damageMultiplier(against: [.fire, .flying]) == 0)
        #expect(PokemonTypeEnum.ground.damageMultiplier(against: [.flying, .fire]) == 0)
    }

    @Test func aComparisonOnlyShowsWhatStandsOut() {
        // Charizard
        #expect(PokemonTypeEnum.strengths(of: [.fire, .flying]) == [.bug, .fighting, .grass, .ice, .steel])
        #expect(PokemonTypeEnum.strengths(of: [.normal]).isEmpty)
        #expect(PokemonTypeEnum.weaknesses(of: [.fire, .flying]) == [
            TypeMatchup(multiplier: 4, types: [.rock]),
            TypeMatchup(multiplier: 2, types: [.electric, .water])
        ])
        #expect([4, 2, 1, 0.5, 0.25, 0].map(TypeMatchup.symbol) == ["×4", "×2", "×1", "×½", "×¼", "×0"])
    }

    @Test func theChartIsComplete() {
        let multipliers = PokemonTypeEnum.allCases.flatMap { attacker in
            PokemonTypeEnum.allCases.map { attacker.damageMultiplier(against: [$0]) }
        }

        #expect(multipliers.filter { $0 == 2 }.count == 51)
        #expect(multipliers.filter { $0 == 0.5 }.count == 61)
        #expect(multipliers.filter { $0 == 0 }.count == 8)
    }
}
