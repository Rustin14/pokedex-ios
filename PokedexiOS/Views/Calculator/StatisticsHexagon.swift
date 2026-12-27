//
//  StatisticsHexagon.swift
//  PokedexiOS
//

import SwiftUI

/// The final statistics around a hexagon, like in the games. Tapping one selects it.
struct StatisticsHexagon: View {
    let build: StatisticsBuild
    let baseStats: BaseStats
    let color: Color
    @Binding var selection: PokemonStatistic

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Clockwise from the top, as in the games.
    private static let corners: [PokemonStatistic] = [
        .hitPoints, .attack, .defense, .speed, .specialDefense, .specialAttack
    ]
    private static let size: CGFloat = 168
    private static let margin: CGFloat = 46

    var body: some View {
        // Large text doesn't fit around the hexagon.
        if dynamicTypeSize > .xLarge {
            VStack(alignment: .leading, spacing: 4) {
                title
                ForEach(PokemonStatistic.allCases, id: \.self, content: row)
            }
        } else {
            chart
                .frame(width: Self.size, height: Self.size)
                .padding(.vertical, Self.margin)
                .frame(maxWidth: .infinity)
                .overlay { labels }
                .overlay(alignment: .topLeading) {
                    title.frame(width: 110, alignment: .leading)
                }
                .overlay(alignment: .topTrailing) { legend }
        }
    }

    private var title: some View {
        Text("Final Statistics")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    private var legend: some View {
        HStack(spacing: 5) {
            Line()
                .stroke(.secondary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                .frame(width: 18, height: 2)
            Text("Unmodified")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 3)
        .accessibilityHidden(true)
    }

    private var chart: some View {
        let values = Self.corners.map { Double(value(of: $0)) }
        let unmodified = Self.corners.map { Double(build.unmodifiedValue(of: $0, base: baseStats.value(of: $0))) }
        // A nature can leave a statistic below its unmodified value.
        let maximum = max((values + unmodified).max() ?? 1, 1)
        let shape = Hexagon(radii: values.map { $0 / maximum })
        return ZStack {
            ForEach([1, 0.66, 0.33], id: \.self) { radius in
                Hexagon(radii: Array(repeating: radius, count: 6))
                    .stroke(.quaternary, lineWidth: 1)
            }
            shape.fill(color.opacity(0.28))
            shape.stroke(color, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
            Hexagon(radii: unmodified.map { $0 / maximum })
                .stroke(.secondary, style: StrokeStyle(lineWidth: 1.5, lineJoin: .round, dash: [4, 3]))
        }
        .accessibilityHidden(true)
    }

    private var labels: some View {
        GeometryReader { geometry in
            let hexagon = CGRect(
                x: (geometry.size.width - Self.size) / 2,
                y: Self.margin,
                width: Self.size,
                height: Self.size
            )
            ForEach(Array(Self.corners.enumerated()), id: \.element) { index, statistic in
                let corner = Hexagon.corner(index, radius: 1, in: hexagon)
                // The top and bottom labels go above and below their corner, and the others beside it.
                let isBeside = index % 3 != 0
                label(for: statistic)
                    .position(
                        x: corner.x + (isBeside ? (index < 3 ? 48 : -48) : 0),
                        y: corner.y + (isBeside ? 0 : (index == 0 ? -25 : 25))
                    )
            }
        }
    }

    private func label(for statistic: PokemonStatistic) -> some View {
        let isSelected = statistic == selection
        return Button {
            selection = statistic
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    Image(systemName: statistic.symbolName)
                        .font(.caption2)
                        .foregroundStyle(isSelected ? .white : statistic.color)
                    Text(statistic.shortTitle)
                        .font(.caption.weight(.medium))
                }
                valueText(of: statistic, arrowColor: isSelected ? .white : nil)
                    .font(.subheadline.bold())
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .fixedSize()
            .padding(.horizontal, 8)
            .frame(minWidth: 44, minHeight: 44)
            .background(isSelected ? statistic.selectedColor : .clear, in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .modifier(StatisticButtonAccessibility(statistic: statistic, value: spokenValue(of: statistic), isSelected: isSelected))
    }

    private func row(for statistic: PokemonStatistic) -> some View {
        let isSelected = statistic == selection
        return Button {
            selection = statistic
        } label: {
            HStack(spacing: 8) {
                Image(systemName: statistic.symbolName)
                    .foregroundStyle(statistic.color)
                    .frame(minWidth: 32)
                Text(statistic.title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                valueText(of: statistic)
                    .fontWeight(.bold)
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 44)
            .background(isSelected ? statistic.color.opacity(0.14) : .clear, in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .modifier(StatisticButtonAccessibility(statistic: statistic, value: spokenValue(of: statistic), isSelected: isSelected))
    }

    private func valueText(of statistic: PokemonStatistic, arrowColor: Color? = nil) -> some View {
        HStack(spacing: 3) {
            if let change = build.natureChange(of: statistic) {
                Image(systemName: change == .raised ? "arrow.up" : "arrow.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(arrowColor ?? (change == .raised ? statistic.color : .secondary))
            }
            Text(value(of: statistic), format: .number)
                .monospacedDigit()
        }
    }

    private func spokenValue(of statistic: PokemonStatistic) -> Text {
        let value = Text(value(of: statistic), format: .number)
        return switch build.natureChange(of: statistic) {
        case .raised: Text("\(value), raised by the nature")
        case .lowered: Text("\(value), lowered by the nature")
        case nil: value
        }
    }

    private func value(of statistic: PokemonStatistic) -> Int {
        build.value(of: statistic, base: baseStats.value(of: statistic))
    }
}

/// Reads a statistic as a single button with its value.
private struct StatisticButtonAccessibility: ViewModifier {
    let statistic: PokemonStatistic
    let value: Text
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(Text(statistic.title))
            .accessibilityValue(value)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct Hexagon: Shape {
    /// From 0 to 1, clockwise from the top.
    let radii: [Double]

    static func corner(_ index: Int, radius: Double, in rect: CGRect) -> CGPoint {
        let angle = Double(index) * .pi / 3 - .pi / 2
        let length = min(rect.width, rect.height) / 2 * radius
        return CGPoint(x: rect.midX + cos(angle) * length, y: rect.midY + sin(angle) * length)
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(radii.enumerated().map { Self.corner($0.offset, radius: $0.element, in: rect) })
        path.closeSubpath()
        return path
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
