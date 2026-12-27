//
//  NaturesView.swift
//  PokedexiOS
//

import SwiftUI

/// All the natures, grouped by the statistic they raise.
struct NaturesView: View {
    var body: some View {
        List {
            ForEach(PokemonNature.Statistic.allCases, id: \.self) { statistic in
                Section {
                    rows(PokemonNature.natures(raising: statistic))
                } header: {
                    Text(LocalizedStringKey(statistic.rawValue))
                }
            }
            Section {
                rows(PokemonNature.natures(raising: nil))
            } header: {
                Text("Neutral")
            } footer: {
                Text("These natures don't change any statistic.")
            }
        }
        .navigationTitle("Natures")
        .navigationBarTitleDisplayMode(.large)
    }

    private func rows(_ natures: [PokemonNature]) -> some View {
        ForEach(natures, id: \.self) { nature in
            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(nature.rawValue))
                    .font(.headline)
                if let effect = nature.effect {
                    let raised = Text(LocalizedStringKey(effect.raised.rawValue))
                    let lowered = Text(LocalizedStringKey(effect.lowered.rawValue))
                    (Text(verbatim: "\(percentage(0.1)) ") + raised)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(Text("Raises \(raised)"))
                    (Text(verbatim: "\(percentage(-0.1)) ") + lowered)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(Text("Lowers \(lowered)"))
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func percentage(_ value: Double) -> String {
        value.formatted(.percent.sign(strategy: .always()))
    }
}

#Preview {
    NavigationStack {
        NaturesView()
    }
}
