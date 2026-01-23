//
//  ContentView.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexContentView: View {
    let persistenceController = CoreDataStack.shared
    @Environment(\.colorScheme) var systemColorScheme
    @StateObject var configViewModel: PokedexConfigurationViewModel = PokedexConfigurationViewModel()

    var body: some View {
        TabView {
            Tab("Pokedex", image: "pokeBall") {
                PokedexList()
                    .environment(\.managedObjectContext, persistenceController.context)
            }
            
            Tab("Favoritos", systemImage: "star.fill") {
                PokedexFavoriteList(viewModel: PokemonFavoritesViewModel())
            }
            
            Tab("Configuración", systemImage: "gear.circle") {
                PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
            }
        }
        .preferredColorScheme(configViewModel.currentTheme)
    }
}

#Preview {
    PokedexContentView()
}
