//
//  PokemonRegion.swift
//  PokedexiOS
//

import Foundation

/// Regions in Pokédex order. The raw value is the stored name and the localization key.
enum PokemonRegion: String, Decodable, CaseIterable {
    case kanto = "Kanto"
    case johto = "Johto"
    case hoenn = "Hoenn"
    case sinnoh = "Sinnoh"
    case unova = "Unova"
    case kalos = "Kalos"
    case alola = "Alola"
    case galar = "Galar"
    case hisui = "Hisui"
    case paldea = "Paldea"

    var mapURL: URL? {
        switch self {
        case .kanto:
            // The original takes 9 MB.
            URL(string: "https://archives.bulbagarden.net/media/upload/thumb/7/7d/PE_Kanto_Map.png/800px-PE_Kanto_Map.png")
        case .johto:
            URL(string: "https://archives.bulbagarden.net/media/upload/6/64/JohtoMap.png")
        case .hoenn:
            URL(string: "https://archives.bulbagarden.net/media/upload/8/85/Hoenn_ORAS.png")
        case .sinnoh:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/6/6a/Sinnoh_DP.jpg/revision/latest/scale-to-width-down/1200")
        case .unova:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/8/88/Unova.jpg/revision/latest/scale-to-width-down/1200")
        case .kalos:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/f/f1/Kalos.jpg/revision/latest/scale-to-width-down/1200")
        case .alola:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/6/6c/Alola.png/revision/latest/scale-to-width-down/1200")
        case .galar:
            URL(string: "https://images.wikidexcdn.net/mwuploads/wikidex/thumb/4/41/latest/20190227161647/Galar.png/1000px-Galar.png")
        case .hisui:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/2/2a/Hisui_Legends_Arceus.png/revision/latest/scale-to-width-down/1200")
        case .paldea:
            URL(string: "https://static.wikia.nocookie.net/pokemon/images/a/a1/Paldea.jpg/revision/latest/scale-to-width-down/1200")
        }
    }
}

extension Pokemon {
    /// `region` as stored, unless it is missing or unknown.
    var homeRegion: PokemonRegion? {
        region.flatMap(PokemonRegion.init(rawValue:))
    }
}
