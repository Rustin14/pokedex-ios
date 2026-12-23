//
//  PokemonCollectionState.swift
//  PokedexiOS
//

import Foundation

/// What is known about a collection before any search is applied.
enum PokemonCollectionSource {
    case loading
    case failed
    case loaded([Pokemon])
}

/// What a collection screen has to show.
enum PokemonCollectionState: Equatable {
    case loading
    case failed
    case empty
    case noResults(query: String)
    case content([Pokemon])

    /// An empty collection takes precedence over a search without results.
    init(source: PokemonCollectionSource, query: String) {
        switch source {
        case .loading:
            self = .loading
        case .failed:
            self = .failed
        case .loaded(let pokemon):
            guard !pokemon.isEmpty else {
                self = .empty
                return
            }

            let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty else {
                self = .content(pokemon)
                return
            }

            let matches = pokemon.filter { pokemon in
                pokemon.name?.english?.localizedCaseInsensitiveContains(query) ?? false
            }
            self = matches.isEmpty ? .noResults(query: query) : .content(matches)
        }
    }
}
