//
//  PokemonNatureTests.swift
//  PokedexiOSTests
//

import Testing
@testable import PokedexiOS

@MainActor
struct PokemonNatureTests {
    @Test func eachPairOfStatisticsHasOneNature() {
        let pairs = PokemonNature.allCases.compactMap(\.effect).map { [$0.raised, $0.lowered] }

        #expect(PokemonNature.allCases.count == 25)
        #expect(pairs.count == 20)
        #expect(Set(pairs).count == 20)
        #expect(pairs.allSatisfy { $0[0] != $0[1] })
    }

    @Test func naturesAreGroupedByTheStatisticTheyRaise() {
        #expect(PokemonNature.natures(raising: .attack) == [.lonely, .adamant, .naughty, .brave])
        #expect(PokemonNature.natures(raising: nil) == [.hardy, .docile, .bashful, .quirky, .serious])
    }
}
