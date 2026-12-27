//
//  NaturesView.swift
//  PokedexiOS
//

import SwiftUI

/// The natures that raise the chosen statistic, and always the ones that don't change any.
struct NaturesView: View {
    @State private var raised = PokemonNature.Statistic.attack
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Raised by 10%")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    statisticPicker
                }
                // One column on iPhone and two on iPad.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16)], spacing: 16) {
                    ForEach(PokemonNature.natures(raising: raised), id: \.self) { nature in
                        NatureCard(nature: nature)
                    }
                }
                neutralCard
            }
            .scenePadding()
        }
        .navigationTitle("Natures")
        .navigationBarTitleDisplayMode(.large)
    }

    @ViewBuilder
    private var statisticPicker: some View {
        let picker = Picker("Raised by 10%", selection: $raised) {
            ForEach(PokemonNature.Statistic.allCases, id: \.self) { statistic in
                if dynamicTypeSize.isAccessibilitySize {
                    Text(statistic.title)
                } else {
                    Text(statistic.shortTitle)
                        .accessibilityLabel(Text(statistic.title))
                }
            }
        }
        // The text of a segmented control doesn't grow with Dynamic Type.
        if dynamicTypeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    private var neutralCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Neutral")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(
                PokemonNature.natures(raising: nil)
                    .map { String(localized: String.LocalizationValue($0.rawValue)) }
                    .formatted(.list(type: .and))
            )
            Text("These natures don't change any statistic.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
    }
}

/// What a nature raises and lowers, in words and as a small chart.
private struct NatureCard: View {
    let nature: PokemonNature
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(LocalizedStringKey(nature.rawValue))
                    .font(.title3.bold())
                if let effect = nature.effect {
                    let raised = Text(effect.raised.title)
                    let lowered = Text(effect.lowered.title)
                    row(raised, change: 0.1, symbol: "arrow.up", color: effect.raised.color, spoken: Text("Raises \(raised)"))
                    row(lowered, change: -0.1, symbol: "arrow.down", color: .secondary, spoken: Text("Lowers \(lowered)"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Large text needs the whole width, and the chart only repeats what it says.
            if !dynamicTypeSize.isAccessibilitySize, let effect = nature.effect {
                chart(raised: effect.raised, lowered: effect.lowered)
            }
        }
        .padding(16)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }

    private func row(_ statistic: Text, change: Double, symbol: String, color: Color, spoken: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol)
                .fontWeight(.bold)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            (Text(change, format: .percent.sign(strategy: .always())).fontWeight(.semibold)
                + Text(verbatim: " ") + statistic)
                .accessibilityLabel(spoken)
        }
        .font(.subheadline)
    }

    /// The heights exaggerate the 10% so that the change can be seen.
    private func chart(raised: PokemonNature.Statistic, lowered: PokemonNature.Statistic) -> some View {
        HStack(spacing: 5) {
            ForEach(PokemonNature.Statistic.allCases, id: \.self) { statistic in
                let isRaised = statistic == raised
                let isLowered = statistic == lowered
                VStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            isRaised ? AnyShapeStyle(statistic.color.gradient)
                                : isLowered ? AnyShapeStyle(.secondary) : AnyShapeStyle(.quaternary)
                        )
                        .frame(width: 14, height: isRaised ? 56 : isLowered ? 20 : 38)
                        .frame(height: 56, alignment: .bottom)
                    Image(systemName: statistic.symbolName)
                        .font(.system(size: 11))
                        .foregroundStyle(isRaised || isLowered ? .primary : .tertiary)
                        .frame(width: 18, height: 14)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private extension PokemonNature.Statistic {
    var title: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }

    /// Fits in one of the five segments on iPhone.
    var shortTitle: LocalizedStringKey {
        switch self {
        case .specialAttack: "Sp. Atk"
        case .specialDefense: "Sp. Def"
        case .attack, .defense, .speed: title
        }
    }

    var color: Color {
        switch self {
        case .attack: .red
        case .defense: .blue
        case .specialAttack: .purple
        case .specialDefense: .green
        case .speed: .orange
        }
    }

    var symbolName: String {
        switch self {
        case .attack: "burst.fill"
        case .defense: "shield.fill"
        case .specialAttack: "wand.and.stars"
        case .specialDefense: "shield.lefthalf.filled"
        case .speed: "hare.fill"
        }
    }
}

#Preview {
    NavigationStack {
        NaturesView()
    }
}
