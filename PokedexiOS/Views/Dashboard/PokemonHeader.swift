//
//  PokemonHeader.swift
//  PokedexiOS
//

import SwiftUI

/// Large presentation of a Pokémon or of one of its regional forms. The artwork goes above the text or beside it, depending on the width.
struct PokemonHeader<Accessory: View>: View {
    @ObservedObject var pokemon: Pokemon
    var form: PokemonForm?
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
            PokemonArtwork(pokemon: pokemon, form: form)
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
            Text(form?.localizedName() ?? pokemon.localizedName())
                .font(.largeTitle.bold())
            // Some forms have another category, which the Pokédex data doesn't include.
            if form == nil {
                Text(pokemon.localizedSpecies())
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            PokemonTypesRow(types: form?.types ?? pokemon.types)
                .font(.subheadline.weight(.medium))
                .padding(.top, 4)
        }
        .multilineTextAlignment(isWide ? .leading : .center)
        .accessibilityElement(children: .combine)
    }
}

/// The types of a Pokémon, one below the other if they don't fit.
struct PokemonTypesRow: View {
    let types: [PokemonTypeEnum]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { labels }
            VStack(alignment: .leading, spacing: 4) { labels }
        }
    }

    private var labels: some View {
        ForEach(types, id: \.self) { type in
            Label {
                Text(type.title)
            } icon: {
                Image(systemName: type.symbolName)
                    .foregroundStyle(type.color)
            }
        }
    }
}

/// Soft color behind a header, which the glass of the toolbar picks up.
struct PokemonBackdrop: View {
    let pokemon: Pokemon
    var form: PokemonForm?

    var body: some View {
        let color = (form?.types ?? pokemon.types).first?.color ?? .gray
        LinearGradient(colors: [color.opacity(0.35), color.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: 760)
            .padding(.top, -300)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
