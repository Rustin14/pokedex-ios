//
//  StatisticsBuildTests.swift
//  PokedexiOSTests
//

import CoreData
import Testing
@testable import PokedexiOS

@MainActor
struct StatisticsBuildTests {
    /// Garchomp, level 78 and adamant: the usual published example of the formula.
    @Test func finalStatisticsMatchAKnownExample() {
        var build = StatisticsBuild()
        build.setLevel(78)
        build.nature = .adamant
        let base = [108, 130, 95, 80, 85, 102]
        let ivs = [24, 12, 30, 16, 23, 5]
        let evs = [74, 190, 91, 48, 84, 23]
        for (index, statistic) in PokemonStatistic.allCases.enumerated() {
            build.setIV(ivs[index], of: statistic)
            build.setEV(evs[index], of: statistic)
        }

        let values = zip(PokemonStatistic.allCases, base).map { build.value(of: $0, base: $1) }

        #expect(values == [289, 278, 193, 135, 171, 171])
    }

    @Test func evsStopWhenTheTotalRunsOut() {
        var build = StatisticsBuild()
        build.setEV(300, of: .attack)
        build.setEV(252, of: .speed)
        #expect(build.ev(of: .attack) == 252)
        #expect(build.remainingEVs == 6)

        build.setEV(252, of: .hitPoints)
        #expect(build.ev(of: .hitPoints) == 6)
        #expect(build.remainingEVs == 0)

        build.setEV(4, of: .defense)
        #expect(build.ev(of: .defense) == 0)

        build.setEV(-4, of: .attack)
        #expect(build.ev(of: .attack) == 0)
        #expect(build.remainingEVs == 252)
    }

    @Test func theLastTwoEVsAreOneStepAndChangeNoStatistic() {
        var build = StatisticsBuild()
        build.setEV(252, of: .attack)
        build.setEV(252, of: .speed)
        build.setEV(4, of: .hitPoints)
        let value = build.value(of: .hitPoints, base: 108)

        build.setEV(8, of: .hitPoints)
        #expect(build.ev(of: .hitPoints) == 6)
        #expect(build.value(of: .hitPoints, base: 108) == value)

        build.setEV(2, of: .hitPoints)
        #expect(build.ev(of: .hitPoints) == 4)

        build.setEV(8, of: .hitPoints)
        build.setEV(0, of: .speed)
        build.setEV(10, of: .hitPoints)
        #expect(build.ev(of: .hitPoints) == 8)
    }

    @Test func levelAndIVsStayInRange() {
        var build = StatisticsBuild()
        build.setLevel(0)
        #expect(build.level == 1)
        build.setLevel(999)
        #expect(build.level == 100)
        build.setIV(40, of: .speed)
        #expect(build.iv(of: .speed) == 31)
        build.setIV(-1, of: .speed)
        #expect(build.iv(of: .speed) == 0)
    }

    @Test func natureNeverChangesTheHitPoints() {
        var build = StatisticsBuild()
        build.nature = .jolly
        #expect(build.natureChange(of: .speed) == .raised)
        #expect(build.natureChange(of: .specialAttack) == .lowered)
        #expect(build.natureChange(of: .hitPoints) == nil)
        #expect(build.natureChange(of: .attack) == nil)
    }

    @Test func shedinjaAlwaysHasOneHitPoint() {
        var build = StatisticsBuild()
        build.setLevel(100)
        build.setEV(252, of: .hitPoints)
        #expect(build.value(of: .hitPoints, base: 1) == 1)
    }

    @Test func theCalculatorWarnsWhenThePokedexCannotBeRead() {
        let pokemon = Pokemon(entity: Pokemon.entity(), insertInto: nil)
        let viewModel = StatisticsCalculatorViewModel(pokemon: pokemon, store: FailingStore())

        viewModel.choosePokemon()

        #expect(viewModel.showReadError)
        #expect(!viewModel.isChoosingPokemon)
    }
}

private struct FailingStore: PokemonFetching {
    func fetchPokemon(_ request: NSFetchRequest<Pokemon>) throws -> [Pokemon] {
        throw CocoaError(.persistentStoreOpen)
    }

    func refreshAllObjects() {}
}
