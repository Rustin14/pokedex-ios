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
    private let importService = PokemonImportService()
    
    init() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else {
            return
        }

        importService.importIfNeeded()
    }
    
    var body: some Scene {
        WindowGroup {
            PokedexContentView(importer: importService)
        }
    }
}
