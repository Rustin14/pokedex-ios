//
//  ContentView.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexContentView: View {
    let persistenceController = CoreDataStack.shared
    let importer: PokemonImporting
    @Environment(\.colorScheme) var systemColorScheme
    @StateObject var configViewModel: PokedexConfigurationViewModel = PokedexConfigurationViewModel()
    @State private var showingSplash: Bool = true

    var body: some View {
        ZStack {
            if showingSplash {
                SplashView {
                    withAnimation {
                        showingSplash = false
                    }
                }
                .transition(.opacity)
                .zIndex(1)
            } else {
                PokedexList(viewModel: PokedexListViewModel(importer: importer))
                    .environment(\.managedObjectContext, persistenceController.context)
                /*TabView {
                    Tab("Pokedex", image: "pokeBall") {
                        
                    }
                    
                    Tab("Favoritos", systemImage: "star.fill") {
                        PokedexFavoriteList(viewModel: PokemonFavoritesViewModel())
                    }
                    
                    Tab("Configuración", systemImage: "gear.circle") {
                        PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
                    }
                }*/
            }
        }
        .preferredColorScheme(configViewModel.currentTheme)
    }
}

#Preview {
    PokedexContentView(importer: PokemonImportService())
}
