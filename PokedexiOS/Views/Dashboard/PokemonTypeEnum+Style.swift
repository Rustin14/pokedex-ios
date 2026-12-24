//
//  PokemonTypeEnum+Style.swift
//  PokedexiOS
//

import SwiftUI

extension PokemonTypeEnum {
    var title: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }

    /// System colors adapt to dark mode and to increased contrast.
    var color: Color {
        switch self {
        case .bug: .green
        case .dark: .brown
        case .dragon: .indigo
        case .electric: .yellow
        case .fairy: .pink
        case .fighting: .red
        case .fire: .orange
        case .flying: .cyan
        case .ghost: .purple
        case .grass: .green
        case .ground: .brown
        case .ice: .teal
        case .normal: .gray
        case .poison: .purple
        case .psychic: .pink
        case .rock: .brown
        case .steel: .gray
        case .water: .blue
        }
    }

    var symbolName: String {
        switch self {
        case .bug: "ladybug.fill"
        case .dark: "moon.fill"
        case .dragon: "lizard.fill"
        case .electric: "bolt.fill"
        case .fairy: "sparkles"
        case .fighting: "figure.boxing"
        case .fire: "flame.fill"
        case .flying: "bird.fill"
        case .ghost: "eyes"
        case .grass: "leaf.fill"
        case .ground: "globe.americas.fill"
        case .ice: "snowflake"
        case .normal: "circle.fill"
        case .poison: "allergens.fill"
        case .psychic: "brain.fill"
        case .rock: "mountain.2.fill"
        case .steel: "shield.fill"
        case .water: "drop.fill"
        }
    }
}
