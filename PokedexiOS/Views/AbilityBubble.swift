//
//  AbilityBubble.swift
//  PokedexiOS
//

import SwiftUI

/// The chosen ability and where its name is, so the bubble can be drawn over the whole screen instead of being clipped by its card.
struct SelectedAbilityKey: PreferenceKey {
    struct Selection {
        let ability: PokemonAbility
        let bounds: Anchor<CGRect>
    }

    static var defaultValue: Selection? { nil }

    static func reduce(value: inout Selection?, nextValue: () -> Selection?) {
        value = value ?? nextValue()
    }
}

/// Description of an ability. It goes right above its name, over any previous ability.
///
/// A popover isn't used because, while it is open, the first tap on another ability only closes it.
struct AbilityBubble: View {
    let description: String
    /// Frame of the name inside the container.
    let source: CGRect
    let containerWidth: CGFloat
    /// Called if there is no room for the bubble between the top of the screen and the name.
    let onCovered: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let arrowSize = CGSize(width: 18, height: 9)

    private var isTrailing: Bool { source.midX > containerWidth / 2 }

    private var arrowInset: CGFloat {
        let distance = isTrailing ? containerWidth - source.midX : source.midX
        return max(distance - arrowSize.width / 2, 16)
    }

    var body: some View {
        VStack(alignment: isTrailing ? .trailing : .leading, spacing: 0) {
            Text(description)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .padding(14)
                .background(.background.tertiary, in: .rect(cornerRadius: 16))
            BubbleArrow()
                .fill(.background.tertiary)
                .frame(width: arrowSize.width, height: arrowSize.height)
                .padding(isTrailing ? .trailing : .leading, arrowInset)
        }
        .frame(
            maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : 300,
            alignment: isTrailing ? .trailing : .leading
        )
        .background {
            GeometryReader { geometry in
                Color.clear.onAppear {
                    if geometry.frame(in: .scrollView).minY < 0 {
                        onCovered()
                    }
                }
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        .frame(
            width: containerWidth,
            height: source.minY,
            alignment: isTrailing ? .bottomTrailing : .bottomLeading
        )
    }
}

private struct BubbleArrow: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines([
                CGPoint(x: rect.minX, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.minY),
                CGPoint(x: rect.midX, y: rect.maxY)
            ])
            path.closeSubpath()
        }
    }
}
