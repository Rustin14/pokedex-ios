//
//  CaptureProgressView.swift
//  PokedexiOS
//

import SwiftUI

/// How much of one or several Pokédex is complete. A Pokémon in several of them counts once.
struct CaptureProgress: Equatable {
    let caught: Int
    let total: Int

    init(of sections: [PokedexSection], caught: Set<Int16>) {
        let ids = Set(sections.flatMap(\.listings).map(\.id))
        self.caught = ids.intersection(caught).count
        total = ids.count
    }

    var fraction: Double {
        total == 0 ? 0 : Double(caught) / Double(total)
    }

    /// Rounded down, so that 100% means that none is left.
    var percentage: String {
        fraction.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down))
    }
}

/// A ring with the percentage inside, over the list.
struct CaptureProgressButton: View {
    let progress: CaptureProgress
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .stroke(.green.opacity(0.25), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: progress.fraction)
                    .stroke(.green, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(progress.percentage)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(8)
                    // It has to fit in the ring. The card shows it larger.
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .frame(width: 56, height: 56)
            .padding(8)
            .background(.thickMaterial, in: .circle)
            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
            .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: progress)
        .accessibilityLabel("Progress")
        .accessibilityValue("\(progress.caught) of \(progress.total) caught")
    }
}

/// The number of Pokémon caught in a game, with a bar for each of its Pokédex.
struct CaptureProgressCard: View {
    let game: PokemonGame
    let isNational: Bool
    let sections: [PokedexSection]
    let caught: Set<Int16>
    @State private var height: CGFloat = 300
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var countSize: CGFloat = 56

    /// The secondary style is too faint on the card in dark mode.
    private let detailColor = Color.primary.opacity(0.65)

    private var progress: CaptureProgress {
        CaptureProgress(of: sections, caught: caught)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                count
                ForEach(sections) { section in
                    bar(title: section.title ?? "Progress", progress: CaptureProgress(of: [section], caught: caught))
                }
            }
            .padding(24)
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: height)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        // The green rows behind would make the gray texts hard to read.
        .presentationBackground(Color(.secondarySystemGroupedBackground))
    }

    private var header: some View {
        // With large text, the name needs the whole width.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            GameIcon(game: game)
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(game.rawValue))
                    .font(.headline)
                Text(isNational ? "National Pokédex" : "Original Pokédex")
                    .font(.subheadline)
                    .foregroundStyle(detailColor)
            }
            if !typeSize.isAccessibilitySize {
                Spacer(minLength: 0)
            }
            Text(progress.percentage)
                .font(.subheadline.bold())
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.green, in: .capsule)
        }
        .accessibilityElement(children: .combine)
    }

    private var count: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(progress.caught, format: .number)
                    .font(.system(size: countSize, weight: .heavy, design: .rounded))
                Text("of \(progress.total) caught")
                    .font(.title3)
                    .foregroundStyle(detailColor)
            }
            Group {
                if progress.caught == progress.total {
                    Text("You've caught them all!")
                } else {
                    Text("Left to catch: \(progress.total - progress.caught)")
                }
            }
            .foregroundStyle(detailColor)
        }
        .accessibilityElement(children: .combine)
    }

    private func bar(title: String, progress: CaptureProgress) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text(LocalizedStringKey(title))
                    .foregroundStyle(detailColor)
                Spacer()
                Text(verbatim: "\(progress.caught) / \(progress.total)")
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
            .font(.subheadline)
            ProgressView(value: progress.fraction)
                .tint(.green)
                .scaleEffect(y: 2)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
