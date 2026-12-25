//
//  PokedexFilter.swift
//  PokedexiOS
//

import Foundation

/// What the Pokédex is limited to. A Pokémon has to meet every condition chosen.
struct PokedexFilter: Hashable {
    var region: PokemonRegion?
    var game: PokemonGame?
    /// Uses the National Pokédex of the game, if it has one, instead of its own.
    var isNational = false

    var isActive: Bool {
        region != nil || game != nil
    }

    /// One section for each Pokédex of the game, in its order, or a single one without a game. Those without matches are left out.
    func sections(of pokemon: [Pokemon], query: String) -> [PokedexSection] {
        let sections = if isNational, let last = game?.lastNationalNumber {
            [nationalSection(of: pokemon.filter { $0.id <= last })]
        } else if let game {
            game.pokedexes.map { pokedex in
                let listings = pokemon.compactMap { $0.listing(in: pokedex) }.sorted { $0.number < $1.number }
                return PokedexSection(
                    title: game.pokedexes.count > 1 ? PokemonGame.pokedexTitle(pokedex) : nil,
                    pokedexIDs: Set(listings.map(\.id)),
                    listings: listings
                )
            }
        } else {
            [PokedexSection(title: nil, listings: pokemon.map { PokemonListing(pokemon: $0) })]
        }

        return sections
            .map { section in
                PokedexSection(
                    title: section.title,
                    pokedexIDs: section.pokedexIDs,
                    listings: section.listings.filter { listing in
                        (region == nil || listing.pokemon.homeRegion == region) && listing.matchesName(query)
                    }
                )
            }
            .filter { !$0.listings.isEmpty }
    }

    private func nationalSection(of pokemon: [Pokemon]) -> PokedexSection {
        PokedexSection(title: nil, pokedexIDs: Set(pokemon.map(\.id)), listings: pokemon.map { PokemonListing(pokemon: $0) })
    }
}

struct PokedexSection: Identifiable, Equatable {
    /// Localization key. `nil` when there is only one section.
    let title: String?
    /// Every Pokémon in the Pokédex of the game, even those that the region or the search leave out. Empty without a game.
    var pokedexIDs: Set<Int16> = []
    let listings: [PokemonListing]

    var id: String? {
        title
    }
}

/// A Pokémon as it appears in a Pokédex.
struct PokemonListing: Identifiable, Equatable {
    let pokemon: Pokemon
    let number: Int16
    /// `nil` when it appears in its original form.
    let form: PokemonForm?

    var id: Int16 {
        pokemon.id
    }

    init(pokemon: Pokemon, number: Int16? = nil, form: PokemonForm? = nil) {
        self.pokemon = pokemon
        self.number = number ?? pokemon.id
        self.form = form
    }

    /// Also finds the regional form by its own name. Everything matches a blank search.
    func matchesName(_ query: String) -> Bool {
        query.isEmpty || pokemon.matchesName(query)
            || [form?.englishName, form?.spanishName].contains { $0?.localizedStandardContains(query) ?? false }
    }
}

private extension Pokemon {
    func listing(in pokedex: String) -> PokemonListing? {
        guard let entry = (pokedexEntries as? Set<PokedexEntry>)?.first(where: { $0.pokedex == pokedex }) else {
            return nil
        }

        let regions = PokemonGame.formRegions(in: pokedex, pokemonID: id).map(\.rawValue)
        // Of the three Tauros of Paldea, the first one is in both games.
        let form = (forms as? Set<PokemonForm> ?? [])
            .filter { regions.contains($0.region ?? .empty) }
            .min { $0.id < $1.id }
        return PokemonListing(pokemon: self, number: entry.number, form: form)
    }
}

extension PokemonGame {
    /// Localization key of a Pokédex that shares its game with others.
    static func pokedexTitle(_ pokedex: String) -> String {
        switch pokedex {
        case "kalos-central": "Central Kalos"
        case "kalos-coastal": "Coastal Kalos"
        case "kalos-mountain": "Mountain Kalos"
        case "isle-of-armor": "Isle of Armor"
        case "crown-tundra": "Crown Tundra"
        case "lumiose-city": "Lumiose City"
        default: pokedex.capitalized
        }
    }

    /// Regions whose forms a Pokédex shows instead of the original Pokémon.
    /// PokéAPI doesn't have this, so it was compared with the Pokédex of each game in Serebii.
    static func formRegions(in pokedex: String, pokemonID: Int16) -> [PokemonRegion] {
        switch pokedex {
        case "original-alola", "updated-alola":
            [.alola]
        case "galar", "isle-of-armor", "crown-tundra":
            [.galar]
        case "hisui":
            [.hisui]
        case "paldea":
            [.paldea]
        case "blueberry":
            // Qwilfish is the only one from Hisui: Typhlosion, Samurott, Decidueye and Braviary are the original ones.
            pokemonID == 211 ? [.hisui] : [.alola, .galar]
        default:
            // In Kitakami, Wooper isn't the Paldea one. Legends: Z-A has both forms of some Pokémon.
            []
        }
    }
}
