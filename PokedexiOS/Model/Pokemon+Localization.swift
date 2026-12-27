//
//  Pokemon+Localization.swift
//  PokedexiOS
//

import Foundation

/// Languages in which Pokémon texts are available.
enum PokemonLanguage {
    case english
    case spanish

    /// The language in which the app is shown.
    static let app = PokemonLanguage(localization: Bundle.main.preferredLocalizations.first)

    init(localization: String?) {
        let languageCode = localization.flatMap { Locale(identifier: $0).language.languageCode }
        self = languageCode == .spanish ? .spanish : .english
    }

    /// English is used when there is no translation.
    fileprivate func text(english: String?, spanish: String?) -> String {
        if self == .spanish, let spanish, !spanish.isEmpty {
            return spanish
        }
        return english ?? .empty
    }
}

extension Pokemon {
    func localizedName(in language: PokemonLanguage = .app) -> String {
        language.text(english: name?.english, spanish: name?.spanish)
    }

    func localizedSpecies(in language: PokemonLanguage = .app) -> String {
        language.text(english: species, spanish: speciesSpanish)
    }

    func localizedDescription(in language: PokemonLanguage = .app) -> String {
        language.text(english: pokemonDescription, spanish: pokemonDescriptionSpanish)
    }

    /// Finds the Pokémon by any of its names, whatever the language of the app.
    func matchesName(_ query: String) -> Bool {
        [name?.english, name?.spanish].contains { name in
            name?.localizedStandardContains(query) ?? false
        }
    }

    /// Everything matches a blank search. The number has to be the whole one, with or without "#".
    func matchesNameOrNumber(_ query: String) -> Bool {
        query.isEmpty || matchesName(query) || [String(id), "#\(id)"].contains(query)
    }
}

extension PokemonForm {
    func localizedName(in language: PokemonLanguage = .app) -> String {
        language.text(english: englishName, spanish: spanishName)
    }
}
