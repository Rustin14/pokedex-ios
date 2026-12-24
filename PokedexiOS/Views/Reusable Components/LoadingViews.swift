//
//  LoadingViews.swift
//  PokedexiOS
//

import SwiftUI

struct LoadingView: View {
    var body: some View {
        ProgressView("Loading Pokémon…")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct LoadFailureView: View {
    var title: LocalizedStringKey = "Couldn't load Pokémon"
    var message: LocalizedStringKey = "Something went wrong. Please try again."
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Retry", action: onRetry)
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
    }
}
