//
//  PokemonDetailViewModel.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 13/11/25.
//

import Foundation
import Combine
import CoreData
import UIKit
import os


// ViewModel
@MainActor
class PokemonDetailViewModel: ObservableObject {
    struct Statistic: Identifiable {
        let id: String
        let title: LocalizedStringResource
        let value: Int16
    }

    enum RegionMap: Equatable {
        /// The region has no map.
        case unavailable
        case loading
        case loaded(UIImage)
        case failed
    }

    // MARK: Published Properties
    @Published var pokemon: Pokemon
    @Published private(set) var map: RegionMap = .unavailable
    @Published var showError: Bool = false
    
    // MARK: Properties
    private let context: NSManagedObjectContext
    private let logger = Logger(subsystem: "PokedexiOS", category: "Detail")
    private let mapLoader: RegionMapLoading
    private var cancellables: Set<AnyCancellable> = []

    var baseStatistics: [Statistic] {
        guard let stats = pokemon.baseStats else {
            return []
        }

        return [
            Statistic(id: "hp", title: "Hit Points", value: stats.hp),
            Statistic(id: "attack", title: "Attack", value: stats.attack),
            Statistic(id: "defense", title: "Defense", value: stats.defense),
            Statistic(id: "special-attack", title: "Special Attack", value: stats.spAttack),
            Statistic(id: "special-defense", title: "Special Defense", value: stats.spDefense),
            Statistic(id: "speed", title: "Speed", value: stats.speed)
        ]
    }
    
    init(pokemon: Pokemon, mapLoader: RegionMapLoading = RegionMapLoader()) {
        self.pokemon = pokemon
        self.mapLoader = mapLoader
        self.context = CoreDataStack.shared.context
        observeDataImportCompletion()
        loadMap()
    }
    
    static func mapUrl(forRegion region: String?) -> String {
        switch region {
        case "Kanto":
            return .kantoMapUrl
        case "Johto":
            return .johtoMapUrl
        case "Hoenn":
            return .hoennMapUrl
        case "Sinnoh":
            return .sinnohMapUrl
        case "Unova":
            return .unovaMapUrl
        case "Kalos":
            return .kalosMapUrl
        case "Alola":
            return .alolaMapUrl
        case "Galar":
            return .galarMapUrl
        case "Hisui":
            return .hisuiMapUrl
        case "Paldea":
            return .paldeaMapUrl
        case .none:
            return .kantoMapUrl
        case .some(_):
            return .empty
        }
    }

    private func observeDataImportCompletion() {
        NotificationCenter.default.publisher(for: .pokemonDataImportDidFinish)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshPokemon()
            }
            .store(in: &cancellables)
    }

    private func refreshPokemon() {
        let objectID = pokemon.objectID

        guard let refreshedPokemon = try? context.existingObject(with: objectID) as? Pokemon else {
            return
        }

        context.refresh(refreshedPokemon, mergeChanges: true)
        pokemon = refreshedPokemon
    }
    
    func toggleFavorite() {
        do {
            try pokemon.toggleFavorite()
        } catch {
            logger.error("Saving a favorite failed: \(error.localizedDescription)")
            showError = true
        }
    }
    
    /// Also used to try again after a failure.
    func loadMap() {
        guard let url = URL(string: Self.mapUrl(forRegion: pokemon.region)) else {
            map = .unavailable
            return
        }

        if let image = mapLoader.cachedImage(for: url) {
            map = .loaded(image)
            return
        }

        map = .loading
        Task { [weak self, mapLoader, logger] in
            do {
                let image = try await mapLoader.image(for: url)
                self?.map = .loaded(image)
            } catch {
                logger.error("Loading a map failed: \(error.localizedDescription)")
                self?.map = .failed
            }
        }
    }
}
