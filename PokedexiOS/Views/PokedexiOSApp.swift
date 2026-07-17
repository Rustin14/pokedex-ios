//
//  PokedexiOSApp.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI
import CoreData

@main
struct PokedexiOSApp: App {
    let persistenceController = CoreDataStack.shared
    
    init() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else {
            return
        }

        let importVersionKey = "pokemonDataImportVersion"
        let currentImportVersion = 2

        if UserDefaults.standard.integer(forKey: importVersionKey) < currentImportVersion {
            PokemonDataImporter.importData(from: "pokedex.json") { result in
                switch result {
                case .success:
                    UserDefaults.standard.set(currentImportVersion, forKey: importVersionKey)
                    NotificationCenter.default.post(name: .pokemonDataImportDidFinish, object: nil)
                case .failure(let error):
                    print("❌ Failed to import Pokemon: \(error)")
                }
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            PokedexContentView()
        }
    }
}
