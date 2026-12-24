//
//  PokemonSplashScreen.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 27/01/26.
//

import SwiftUI

struct SplashView: View {
    // MARK: View Properties
    @State private var rotationAngle: Double = 0
    @State private var opacity: Double = 1
    @State private var circleOpacity: Double = 0
    @State private var circleScale: Double = 0
    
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
        .ignoresSafeArea()
        .onAppear {
            animateSequence()
        }
    }
    
    private func animateSequence() {
        withAnimation(.easeInOut(duration: 0.6)) {
            rotationAngle = 360
        } completion: {
            withAnimation(.easeIn(duration: 0.4)) {
                opacity = 0
                circleScale = 32
                circleOpacity = 1
            } completion: {
                onAnimationComplete()
            }
        }
    }
}
