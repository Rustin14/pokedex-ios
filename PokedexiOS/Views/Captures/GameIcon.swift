//
//  GameIcon.swift
//  PokedexiOS
//

import SwiftUI

/// Initials of a game over its colors, one for each edition. The name goes next to it, so VoiceOver skips it.
struct GameIcon: View {
    let game: PokemonGame
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 40

    var body: some View {
        Text(LocalizedStringKey(game.rawValue), tableName: "GameInitials")
            .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(.white)
            .padding(size * 0.08)
            .frame(width: size, height: size)
            .background(background, in: .rect(cornerRadius: size * 0.25))
            .accessibilityHidden(true)
    }

    private var background: LinearGradient {
        let (first, second) = game.iconColors
        return LinearGradient(
            stops: [.init(color: Color(hex: first), location: 0.5), .init(color: Color(hex: second), location: 0.5)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private extension PokemonGame {
    /// Dark enough for white text, with a contrast of at least 4.5.
    var iconColors: (UInt32, UInt32) {
        switch self {
        case .redBlue: (0xC62828, 0x1E5AA8)
        case .yellow: (0x8F6A00, 0x8F6A00)
        case .goldSilver: (0x8A6914, 0x6B7280)
        case .crystal: (0x1F7A8C, 0x1F7A8C)
        case .rubySapphire: (0xA3142F, 0x1F4E9E)
        case .fireRedLeafGreen: (0xC2410C, 0x3F7D20)
        case .emerald: (0x0B7A4B, 0x0B7A4B)
        case .diamondPearl: (0x3B6FA0, 0xA8487A)
        case .platinum: (0x6B6B73, 0x6B6B73)
        case .heartGoldSoulSilver: (0x8A6914, 0x64748B)
        case .blackWhite: (0x1C1C1E, 0x6E6E73)
        case .black2White2: (0x243B55, 0x6B7280)
        case .xy: (0x1D4ED8, 0xB91C1C)
        case .omegaRubyAlphaSapphire: (0xC2372B, 0x2563EB)
        case .sunMoon: (0xB45309, 0x4C3A9E)
        case .ultraSunUltraMoon: (0xB93815, 0x5B21B6)
        case .letsGo: (0x8A6D00, 0x8B5A2B)
        case .swordShield: (0x0E7490, 0xBE185D)
        case .brilliantDiamondShiningPearl: (0x2B6CB0, 0xB83280)
        case .legendsArceus: (0x2F5D62, 0x2F5D62)
        case .scarletViolet: (0xB3261E, 0x6D28D9)
        case .legendsZA: (0x15803D, 0x15803D)
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
