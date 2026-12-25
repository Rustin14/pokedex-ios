//
//  PokemonGame.swift
//  PokedexiOS
//

import Foundation

/// Main games in release order, with those that share a Pokédex and their expansions together.
/// The raw value is the localization key. It also identifies the game in `CaughtPokemon`, so changing it loses what the user marked.
enum PokemonGame: String, CaseIterable {
    case redBlue = "Red & Blue"
    case yellow = "Yellow"
    case goldSilver = "Gold & Silver"
    case crystal = "Crystal"
    case rubySapphire = "Ruby & Sapphire"
    case fireRedLeafGreen = "FireRed & LeafGreen"
    case emerald = "Emerald"
    case diamondPearl = "Diamond & Pearl"
    case platinum = "Platinum"
    case heartGoldSoulSilver = "HeartGold & SoulSilver"
    case blackWhite = "Black & White"
    case black2White2 = "Black 2 & White 2"
    case xy = "X & Y"
    case omegaRubyAlphaSapphire = "Omega Ruby & Alpha Sapphire"
    case sunMoon = "Sun & Moon"
    case ultraSunUltraMoon = "Ultra Sun & Ultra Moon"
    case letsGo = "Let’s Go, Pikachu! & Let’s Go, Eevee!"
    case swordShield = "Sword & Shield"
    case brilliantDiamondShiningPearl = "Brilliant Diamond & Shining Pearl"
    case legendsArceus = "Legends: Arceus"
    case scarletViolet = "Scarlet & Violet"
    case legendsZA = "Legends: Z-A"

    /// `PokedexEntry.pokedex` of each of its Pokédex, with the main one first. A Pokémon can be in several.
    var pokedexes: [String] {
        switch self {
        case .redBlue, .yellow, .fireRedLeafGreen:
            ["kanto"]
        case .goldSilver, .crystal:
            ["original-johto"]
        case .rubySapphire, .emerald:
            ["hoenn"]
        case .diamondPearl, .brilliantDiamondShiningPearl:
            ["original-sinnoh"]
        case .platinum:
            ["extended-sinnoh"]
        case .heartGoldSoulSilver:
            ["updated-johto"]
        case .blackWhite:
            ["original-unova"]
        case .black2White2:
            ["updated-unova"]
        case .xy:
            ["kalos-central", "kalos-coastal", "kalos-mountain"]
        case .omegaRubyAlphaSapphire:
            ["updated-hoenn"]
        case .sunMoon:
            ["original-alola"]
        case .ultraSunUltraMoon:
            ["updated-alola"]
        case .letsGo:
            ["letsgo-kanto"]
        case .swordShield:
            ["galar", "isle-of-armor", "crown-tundra"]
        case .legendsArceus:
            ["hisui"]
        case .scarletViolet:
            ["paldea", "kitakami", "blueberry"]
        case .legendsZA:
            ["lumiose-city", "hyperspace"]
        }
    }

    /// Last number of its National Pokédex, or `nil` if it doesn't have one or if it has the same Pokémon as its own.
    /// PokéAPI doesn't say it, but it has the Pokédex texts of every Pokémon up to this number only for these games.
    var lastNationalNumber: Int16? {
        switch self {
        case .rubySapphire, .fireRedLeafGreen, .emerald:
            386
        case .diamondPearl, .platinum, .heartGoldSoulSilver, .brilliantDiamondShiningPearl:
            493
        case .blackWhite, .black2White2:
            649
        case .xy, .omegaRubyAlphaSapphire:
            721
        case .redBlue, .yellow, .goldSilver, .crystal, .sunMoon, .ultraSunUltraMoon, .letsGo, .swordShield,
             .legendsArceus, .scarletViolet, .legendsZA:
            nil
        }
    }
}
