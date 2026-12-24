//
//  String+Constants.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 22/09/25.
//

extension String {
    static var fetchByIdQuery: String { return "id == %d" }
    static var fetchByFavorites: String { return "isFavorite == YES"}
    static var fetchByTypeQuery: String { return "ANY type.typeName == %@" }
    static var kantoMapUrl: String { return "https://archives.bulbagarden.net/media/upload/7/7d/PE_Kanto_Map.png" }
    static var johtoMapUrl: String { return "https://archives.bulbagarden.net/media/upload/6/64/JohtoMap.png" }
    static var hoennMapUrl: String { return "https://archives.bulbagarden.net/media/upload/8/85/Hoenn_ORAS.png" }
    static var sinnohMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/6/6a/Sinnoh_DP.jpg/revision/latest/scale-to-width-down/1200" }
    static var unovaMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/8/88/Unova.jpg/revision/latest/scale-to-width-down/1200" }
    static var kalosMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/f/f1/Kalos.jpg/revision/latest/scale-to-width-down/1200" }
    static var alolaMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/6/6c/Alola.png/revision/latest/scale-to-width-down/1200" }
    static var galarMapUrl: String { return "https://images.wikidexcdn.net/mwuploads/wikidex/thumb/4/41/latest/20190227161647/Galar.png/1000px-Galar.png" }
    static var hisuiMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/2/2a/Hisui_Legends_Arceus.png/revision/latest/scale-to-width-down/1200" }
    static var paldeaMapUrl: String { return "https://static.wikia.nocookie.net/pokemon/images/a/a1/Paldea.jpg/revision/latest/scale-to-width-down/1200" }
    
}
	
