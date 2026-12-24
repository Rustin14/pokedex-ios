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
    @State private var isStoreLoaded = CoreDataStack.shared.isStoreLoaded

    init() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              persistenceController.isStoreLoaded else {
            return
        }

        importService.importIfNeeded()
    }
    
    var body: some Scene {
        WindowGroup {
            if isStoreLoaded {
                PokedexContentView(importer: importService)
            } else {
                LoadFailureView(
                    title: "Couldn't open the Pokédex",
                    message: "Nothing has been deleted. Check that your device has free space and try again.",
                    onRetry: retryLoadingStore
                )
            }
        }
    }

    private func retryLoadingStore() {
        persistenceController.loadStore()
        guard persistenceController.isStoreLoaded else {
            return
        }
        importService.importIfNeeded()
        isStoreLoaded = true
    }
}
