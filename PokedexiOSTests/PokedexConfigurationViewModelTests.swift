//
//  PokedexConfigurationViewModelTests.swift
//  PokedexiOSTests
//

import Foundation
import SwiftUI
import Testing
@testable import PokedexiOS

@MainActor
final class PokedexConfigurationViewModelTests {
    private let suiteName = UUID().uuidString
    private let userDefaults: UserDefaults

    init() throws {
        userDefaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    @Test func followsTheSystemByDefault() {
        #expect(PokedexConfigurationViewModel(userDefaults: userDefaults).currentTheme == nil)
    }

    @Test(arguments: [(true, ColorScheme.dark), (false, .light)])
    func keepsAModeChosenBeforeTheDefaultChanged(isDarkMode: Bool, theme: ColorScheme) {
        userDefaults.set(isDarkMode, forKey: "isDarkMode")

        #expect(PokedexConfigurationViewModel(userDefaults: userDefaults).currentTheme == theme)
    }

    @Test func aModeChosenNowIsKept() {
        let viewModel = PokedexConfigurationViewModel(userDefaults: userDefaults)
        viewModel.isSystemTheme = false
        viewModel.toggleTheme()

        #expect(PokedexConfigurationViewModel(userDefaults: userDefaults).currentTheme == .dark)
    }

    @Test func followingTheSystemIsKeptAfterChoosingAMode() {
        userDefaults.set(true, forKey: "isDarkMode")
        userDefaults.set(true, forKey: "isSystemTheme")

        #expect(PokedexConfigurationViewModel(userDefaults: userDefaults).currentTheme == nil)
    }
}
