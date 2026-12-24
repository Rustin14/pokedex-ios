//
//  PokedexConfigurationViewModel.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 23/01/26.
//

import SwiftUI
import Combine

class PokedexConfigurationViewModel: ObservableObject {
    // MARK: Published Properties
    @AppStorage var isDarkMode: Bool {
        didSet { objectWillChange.send() }
    }
    @AppStorage var isSystemTheme: Bool {
        didSet { objectWillChange.send() }
    }
    
    init(userDefaults: UserDefaults = .standard) {
        // Following the system wasn't the default before, so a saved mode was chosen by the user.
        let hasChosenMode = userDefaults.object(forKey: "isDarkMode") != nil
        _isDarkMode = AppStorage(wrappedValue: false, "isDarkMode", store: userDefaults)
        _isSystemTheme = AppStorage(wrappedValue: !hasChosenMode, "isSystemTheme", store: userDefaults)
    }

    var currentTheme: ColorScheme? {
        isSystemTheme ? nil : (isDarkMode ? .dark : .light)
    }
    
    func toggleTheme() {
        isDarkMode.toggle()
    }
}
