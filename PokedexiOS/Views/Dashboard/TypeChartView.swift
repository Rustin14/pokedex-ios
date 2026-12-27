//
//  TypeChartView.swift
//  PokedexiOS
//

import SwiftUI

/// Offers all the types to see the strengths and weaknesses of one of them.
struct TypeChartView: View {
    @State private var selection: PokemonTypeEnum?
    @ScaledMetric(relativeTo: .body) private var minimumWidth: CGFloat = 156
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// On an iPad, the matchups go below the grid. Without that much room, they are another screen.
    private var showsMatchupsBelow: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose a type to see its strengths and weaknesses.")
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 12)], spacing: 12) {
                    ForEach(PokemonTypeEnum.allCases, id: \.self) { type in
                        if showsMatchupsBelow {
                            Button {
                                selection = type
                            } label: {
                                label(for: type)
                                    .overlay {
                                        if type == selection {
                                            RoundedRectangle(cornerRadius: 16)
                                                .strokeBorder(type.color, lineWidth: 3)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(type == selection ? .isSelected : [])
                        } else {
                            NavigationLink {
                                ScrollView {
                                    TypeMatchupsView(type: type)
                                        .scenePadding()
                                }
                                .navigationTitle(type.title)
                                .navigationBarTitleDisplayMode(.large)
                            } label: {
                                label(for: type)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if showsMatchupsBelow, let selection {
                    Text(selection.title)
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, 8)
                    TypeMatchupsView(type: selection)
                }
            }
            .scenePadding()
        }
        .navigationTitle("Type Chart")
        .navigationBarTitleDisplayMode(.large)
    }

    private func label(for type: PokemonTypeEnum) -> some View {
        PokemonTypeLabel(type: type)
            .padding(12)
            .background(.background.secondary, in: .rect(cornerRadius: 16))
            .contentShape(.rect)
    }
}

/// Strengths and weaknesses of a type, both attacking and defending.
private struct TypeMatchupsView: View {
    let type: PokemonTypeEnum

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // One column on iPhone and two on iPad.
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 320), spacing: 24, alignment: .top)],
                alignment: .leading,
                spacing: 32
            ) {
                section(
                    "Attack",
                    explanation: "Damage dealt by moves of this type",
                    matchups: type.attackMatchups
                )
                section(
                    "Defense",
                    explanation: "Damage taken by Pokémon of this type",
                    matchups: PokemonTypeEnum.defenseMatchups(of: [type])
                )
            }
            Text("Damage is normal (×1) for the types not shown.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func section(
        _ title: LocalizedStringKey,
        explanation: LocalizedStringKey,
        matchups: [TypeMatchup]
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(explanation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(matchups, id: \.multiplier) { matchup in
                TypeMatchupView(matchup: matchup)
                    .padding(16)
                    .background(.background.secondary, in: .rect(cornerRadius: 16))
            }
        }
    }
}

/// Types that deal or take the same damage, below that damage.
struct TypeMatchupView: View {
    let matchup: TypeMatchup
    @ScaledMetric(relativeTo: .body) private var minimumTypeWidth: CGFloat = 124

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title(for: matchup.multiplier)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumTypeWidth), spacing: 12)], spacing: 8) {
                ForEach(matchup.types, id: \.self) { type in
                    PokemonTypeLabel(type: type)
                }
            }
        }
    }

    private func title(for multiplier: Double) -> Text {
        switch multiplier {
        case 4: Text("Quadruple damage (×4)")
        case 2: Text("Double damage (×2)")
        case 0.5: Text("Half damage (×½)")
        case 0.25: Text("Quarter damage (×¼)")
        case 0: Text("No damage (×0)")
        default: Text(verbatim: "×\(multiplier.formatted())")
        }
    }
}

#Preview {
    NavigationStack {
        TypeChartView()
    }
}
