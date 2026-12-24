//
//  ContentView.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokedexContentView: View {
    let importer: PokemonImporting
    @StateObject var configViewModel: PokedexConfigurationViewModel = PokedexConfigurationViewModel()
    @State private var showingSplash: Bool = !UIAccessibility.isReduceMotionEnabled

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
                PokedexTabView(importer: importer)
            }
        }
        .preferredColorScheme(configViewModel.currentTheme)
    }
}

#Preview {
    PokedexContentView(importer: PokemonImportService())
}
