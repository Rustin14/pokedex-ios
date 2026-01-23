//
//  PokedexConfiguration.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 23/01/26.
//

import SwiftUI

struct PokedexConfiguration: View {
    // MARK: Properties
    @StateObject var configurationViewModel: PokedexConfigurationViewModel
    
    var body: some View {
        NavigationSplitView {
            List {
                // Theme Toggle
                Section() {
                    Toggle(isOn: Binding(
                        get: { configurationViewModel.isSystemTheme },
                        set: { newValue in
                            withAnimation(.easeInOut(duration: 0.2)) {
                                configurationViewModel.isSystemTheme = newValue
                            }
                        }
                    )) {
                        HStack {
                            Text("Tema del sistema")
                                .bold()
                        }
                    }
                    
                    if !configurationViewModel.isSystemTheme {
                        Toggle(isOn: Binding(
                            get: { configurationViewModel.currentTheme == .dark },
                            set: { _ in configurationViewModel.toggleTheme() }
                        )) {
                            HStack {
                                Text("Modo oscuro")
                                    .bold()
                            }
                        }
                        .transition(.scale)
                    }
                }
                header: {
                    Text("Tema")
                }
                
            }
            .navigationTitle("Configuración")
        } detail: {
            Text("Configuración")
        }
    }
}

#Preview {
    PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
}
