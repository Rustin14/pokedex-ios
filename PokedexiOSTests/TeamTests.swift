//
//  TeamTests.swift
//  PokedexiOSTests
//

import CoreData
import Testing
@testable import PokedexiOS

@MainActor
struct TeamTests {
    private let context: NSManagedObjectContext

    init() {
        context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = NSPersistentStoreCoordinator(
            managedObjectModel: CoreDataStack.shared.persistentContainer.managedObjectModel
        )
    }

    @Test func theSampleTeamKeepsItsOwnOrder() {
        let pokedex = [1, 282, 445, 591, 727, 730].map(makePokemon)

        #expect(Team.sample(from: pokedex).members.map(\.id) == [445, 727, 591, 282, 730])
    }

    @Test func theSampleTeamSkipsMissingPokemon() {
        #expect(Team.sample(from: [makePokemon(id: 282)]).members.map(\.id) == [282])
        #expect(Team.sample(from: []).members.isEmpty)
    }

    private func makePokemon(id: Int16) -> Pokemon {
        let pokemon = Pokemon(context: context)
        pokemon.id = id
        return pokemon
    }
}
