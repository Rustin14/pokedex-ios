//
//  PokedexConfiguration.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 23/01/26.
//

import SwiftUI

struct PokedexConfiguration: View {
    // MARK: Properties
    @StateObject private var configurationViewModel: PokedexConfigurationViewModel
    private let usesParentNavigation: Bool

    init(
        configurationViewModel: PokedexConfigurationViewModel,
        usesParentNavigation: Bool = false
    ) {
        _configurationViewModel = StateObject(wrappedValue: configurationViewModel)
        self.usesParentNavigation = usesParentNavigation
    }
    
    private var configurationContent: some View {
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
    }

    var body: some View {
        if usesParentNavigation {
            configurationContent
        } else {
            NavigationSplitView {
                configurationContent
            } detail: {
                Text("Configuración")
            }
        }
    }
}

#Preview {
    PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
}
