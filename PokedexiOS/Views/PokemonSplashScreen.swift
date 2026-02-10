//
//  PokemonSplashScreen.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 27/01/26.
//

import SwiftUI

struct SplashView: View {
    // MARK: View Properties
    @State private var scale: CGFloat = 1
    @State private var rotationAngle: Double = 90
    @State private var opacity: Double = 1
    @State private var circleOpacity: Double = 0
    @State private var circleScale: Double = 0
    
    // MARK: Theme Properties
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @AppStorage("isSystemTheme") private var isSystemTheme: Bool = false
    @Environment(\.colorScheme) var systemColorScheme
    
    var onAnimationComplete: () -> Void // Callback
    
    var body: some View {
        ZStack {
            Image(systemName: "circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .foregroundColor(.red)
                .scaleEffect(circleScale)
                .opacity(circleOpacity)
                .zIndex(0)
            
            Image(.pokeBall)
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .opacity(opacity)
                .rotation3DEffect(
                    .degrees(rotationAngle),
                    axis: (x: 0, y: 0, z: 1)
                )
                .zIndex(1)
        }
        .background(isSystemTheme ? (systemColorScheme == .dark ? .black : .white) : (isDarkMode ? .black : .white))
        .ignoresSafeArea()
        .onAppear {
            animateSequence()
        }
    }
    
    private func animateSequence() {
        // Rotation Phase
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            withAnimation(
                .easeInOut(duration: 0.5)
                .repeatForever(autoreverses: true)
            ) {
                rotationAngle = 720
            }
        }
            
        // Fade Out
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeIn(duration: 1)) {
                opacity = 0
                circleScale = 32
                circleOpacity = 1
            }
        }
            
        // Callback notify
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                onAnimationComplete()
            }
        }
}
