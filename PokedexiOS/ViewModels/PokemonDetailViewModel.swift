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

    // MARK: Published Properties
    @Published var pokemon: Pokemon
    @Published var mapImage: UIImage? = nil
    @Published var showError: Bool = false
    var regionMap: String = .empty
    
    // MARK: Properties
    private let context: NSManagedObjectContext
    private let logger = Logger(subsystem: "PokedexiOS", category: "Detail")
    private static let imageCache = NSCache<NSString, UIImage>()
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
    
    init(pokemon: Pokemon) {
        self.pokemon = pokemon
        self.context = CoreDataStack.shared.context
        observeDataImportCompletion()
        regionMap = Self.mapUrl(forRegion: pokemon.region)
        loadImageAndCacheIt(urlString: regionMap)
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
    
    private func loadImageAndCacheIt(urlString: String) {
        guard let url: URL = URL(string: urlString) else {
            return
        }
        
        let cacheKey = urlString as NSString

        // Primero revisa si ya está en cache
        if let cachedImage = Self.imageCache.object(forKey: cacheKey) {
            mapImage = cachedImage
            return
        }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let image = UIImage(data: data) else {
                return
            }

            DispatchQueue.main.async {
                guard let self else {
                    return
                }
                Self.imageCache.setObject(image, forKey: urlString as NSString)
                self.mapImage = image
            }
        }.resume()
    }
}
