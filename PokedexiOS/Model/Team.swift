//
//  Team.swift
//  PokedexiOS
//

/// Pokémon chosen to battle together.
struct Team: Hashable {
    static let maximumSize = 6

    /// Key of the translated name.
    let name: String
    let members: [Pokemon]

    /// shortcut: the only team until they can be created and saved, replace it then.
    static func sample(from pokedex: [Pokemon]) -> Team {
        // Garchomp, Incineroar, Amoonguss, Gardevoir and Primarina.
        let numbers: [Int16] = [445, 727, 591, 282, 730]
        return Team(
            name: "Sample Team",
            members: numbers.compactMap { number in pokedex.first { $0.id == number } }
        )
    }
}
