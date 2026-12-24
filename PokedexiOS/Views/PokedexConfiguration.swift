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

    init(configurationViewModel: PokedexConfigurationViewModel) {
        _configurationViewModel = StateObject(wrappedValue: configurationViewModel)
    }
    
    var body: some View {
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
                        Text("Use System Theme")
                            .bold()
                    }
                }

                if !configurationViewModel.isSystemTheme {
                    Toggle(isOn: Binding(
                        get: { configurationViewModel.currentTheme == .dark },
                        set: { _ in configurationViewModel.toggleTheme() }
                    )) {
                        HStack {
                            Text("Dark Mode")
                                .bold()
                        }
                    }
                    .transition(.scale)
                }
            }
            header: {
                Text("Theme")
            }

        }
        .navigationTitle("Settings")
    }
}

#Preview {
    PokedexConfiguration(configurationViewModel: PokedexConfigurationViewModel())
}
