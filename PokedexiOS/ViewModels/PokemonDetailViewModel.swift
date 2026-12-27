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
    /// The whole evolution line, or `nil` if it couldn't be read.
    @Published private(set) var evolutions: [EvolutionStage]? = []
    @Published var showError: Bool = false
    
    // MARK: Properties
    private let logger = Logger(subsystem: "PokedexiOS", category: "Detail")
    private let mapLoader: ImageLoading
    private let store: PokemonFetching?
    /// The region `map` belongs to.
    private var mapRegion: PokemonRegion?
    private var cancellables: Set<AnyCancellable> = []

    var baseStatistics: [Statistic] {
        pokemon.baseStatistics
    }
    
    /// The evolutions are read from the context of the Pokémon unless there is another `store`.
    init(pokemon: Pokemon, mapLoader: ImageLoading = ImageLoader(), store: PokemonFetching? = nil) {
        self.pokemon = pokemon
        self.mapLoader = mapLoader
        self.store = store ?? pokemon.managedObjectContext
        observeDataImportCompletion()
        loadMap()
        loadEvolutions()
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
        guard let context = pokemon.managedObjectContext,
              let refreshedPokemon = try? context.existingObject(with: pokemon.objectID) as? Pokemon else {
            return
        }

        context.refresh(refreshedPokemon, mergeChanges: true)
        pokemon = refreshedPokemon
        loadEvolutions()

        if pokemon.homeRegion != mapRegion {
            loadMap()
        }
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
    func loadEvolutions() {
        do {
            evolutions = try store.map(pokemon.evolutionLine)
        } catch {
            logger.error("Reading the evolutions failed: \(error.localizedDescription)")
            evolutions = nil
        }
    }

    /// Also used to try again after a failure.
    func loadMap() {
        let region = pokemon.homeRegion
        mapRegion = region

        guard let url = region?.mapURL else {
            map = .unavailable
            return
        }

        if let image = mapLoader.cachedImage(for: url) {
            map = .loaded(image)
            return
        }

        map = .loading
        Task { [weak self, mapLoader, logger] in
            let result: RegionMap
            do {
                result = .loaded(try await mapLoader.image(for: url))
            } catch {
                logger.error("Loading a map failed: \(error.localizedDescription)")
                result = .failed
            }

            // An import can change the region while its map was loading.
            guard let self, self.mapRegion == region else {
                return
            }
            self.map = result
        }
    }
}

extension Pokemon {
    /// Empty if they are missing.
    var baseStatistics: [PokemonDetailViewModel.Statistic] {
        guard let stats = baseStats else {
            return []
        }

        return [
            .init(id: "hp", title: "Hit Points", value: stats.hp),
            .init(id: "attack", title: "Attack", value: stats.attack),
            .init(id: "defense", title: "Defense", value: stats.defense),
            .init(id: "special-attack", title: "Special Attack", value: stats.spAttack),
            .init(id: "special-defense", title: "Special Defense", value: stats.spDefense),
            .init(id: "speed", title: "Speed", value: stats.speed)
        ]
    }
}
