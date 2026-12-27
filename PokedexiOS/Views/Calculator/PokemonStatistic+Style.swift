//
//  PokemonStatistic+Style.swift
//  PokedexiOS
//

import SwiftUI

extension PokemonStatistic {
    var title: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }

    var shortTitle: LocalizedStringKey {
        natureStatistic?.shortTitle ?? "HP"
    }

    var color: Color {
        natureStatistic?.color ?? .pink
    }

    /// Dark enough for white text.
    var selectedColor: Color {
        let isLight = self == .specialDefense || self == .speed
        return color.mix(with: .black, by: isLight ? 0.4 : 0.18)
    }

    var symbolName: String {
        natureStatistic?.symbolName ?? "heart.fill"
    }
}
