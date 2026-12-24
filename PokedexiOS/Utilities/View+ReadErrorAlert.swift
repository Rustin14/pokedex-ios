//
//  View+ReadErrorAlert.swift
//  PokedexiOS
//

import SwiftUI

extension View {
    /// For a failed reading while there is already content on screen.
    func readErrorAlert(isPresented: Binding<Bool>) -> some View {
        alert("Couldn't load Pokémon", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong. Please try again.")
        }
    }
}
