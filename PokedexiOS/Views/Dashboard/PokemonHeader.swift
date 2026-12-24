//
//  PokemonHeader.swift
//  PokedexiOS
//

import SwiftUI

/// Large presentation of a Pokémon. The artwork goes above the text or beside it, depending on the width.
struct PokemonHeader<Accessory: View>: View {
    @ObservedObject var pokemon: Pokemon
    let caption: Text
    @ViewBuilder let accessory: Accessory

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isWide: Bool {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
    }

    private var layout: AnyLayout {
        isWide
            ? AnyLayout(HStackLayout(spacing: 40))
            : AnyLayout(VStackLayout(spacing: 16))
    }

    var body: some View {
        layout {
            PokemonArtwork(pokemon: pokemon)
                .frame(width: isWide ? 320 : 240, height: isWide ? 320 : 240)

            VStack(alignment: isWide ? .leading : .center, spacing: 16) {
                information
                accessory
            }
            .frame(maxWidth: isWide ? 420 : .infinity, alignment: isWide ? .leading : .center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var information: some View {
        VStack(alignment: isWide ? .leading : .center, spacing: 6) {
            caption
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(pokemon.localizedName())
                .font(.largeTitle.bold())
            Text(pokemon.localizedSpecies())
                .font(.body)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                ForEach(pokemon.types, id: \.self) { type in
                    Label {
                        Text(type.title)
                    } icon: {
                        Image(systemName: type.symbolName)
                            .foregroundStyle(type.color)
                    }
                }
            }
            .font(.subheadline.weight(.medium))
            .padding(.top, 4)
        }
        .multilineTextAlignment(isWide ? .leading : .center)
        .accessibilityElement(children: .combine)
    }
}

/// Soft color behind a header, which the glass of the toolbar picks up.
struct PokemonBackdrop: View {
    let pokemon: Pokemon

    var body: some View {
        let color = pokemon.types.first?.color ?? .gray
        LinearGradient(colors: [color.opacity(0.35), color.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: 760)
            .padding(.top, -300)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
