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
    @AppStorage("isDarkMode") var isDarkMode: Bool = false {
        didSet { objectWillChange.send() }
    }
    @AppStorage("isSystemTheme") var isSystemTheme: Bool = false {
        didSet { objectWillChange.send() }
    }
    
    var currentTheme: ColorScheme? {
        isSystemTheme ? nil : (isDarkMode ? .dark : .light)
    }
    
    func toggleTheme() {
        isDarkMode.toggle()
    }
}
