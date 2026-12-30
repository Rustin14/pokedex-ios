//
//  TeamView.swift
//  PokedexiOS
//

import SwiftUI

/// A team as cards that slide sideways and fill the room between the bars.
struct TeamView: View {
    let team: Team

    /// Optional because `scrollPosition` needs it.
    @State private var page: Int? = 0

    private var pageCount: Int {
        min(team.members.count + 1, Team.maximumSize)
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geometry in
                cards(containerWidth: geometry.size.width)
            }
            // iPhone Duo can have the bars at one side, and the next card would show below them.
            .clipped()
            TeamPageControl(page: Binding { page ?? 0 } set: { page = $0 }, count: pageCount)
        }
        .padding(.top, 8)
        .navigationTitle(LocalizedStringKey(team.name))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func cards(containerWidth: CGFloat) -> some View {
        // The margins let the next card show, and center the cards where they can't be wider.
        let width = max(min(containerWidth - 48, 520), 0)
        return ScrollView(.horizontal) {
            // Every card is measured at once, so all of them use the same layout.
            ViewThatFits(in: .vertical) {
                ForEach(TeamCardLayout.allCases, id: \.self) { layout in
                    row(layout, cardWidth: width)
                }
                row(nil, cardWidth: width)
            }
        }
        .contentMargins(.horizontal, (containerWidth - width) / 2, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
    }

    /// Without a layout, the cards scroll vertically.
    private func row(_ layout: TeamCardLayout?, cardWidth: CGFloat) -> some View {
        HStack(spacing: 10) {
            ForEach(0..<pageCount, id: \.self) { index in
                card(at: index, layout: layout)
                    .frame(width: cardWidth)
                    .frame(maxHeight: .infinity)
            }
        }
        .scrollTargetLayout()
    }

    @ViewBuilder
    private func card(at index: Int, layout: TeamCardLayout?) -> some View {
        if team.members.indices.contains(index) {
            TeamCard(pokemon: team.members[index], layout: layout)
        } else {
            EmptyTeamCard()
        }
    }
}

/// The system page dots, which VoiceOver can also adjust.
private struct TeamPageControl: UIViewRepresentable {
    @Binding var page: Int
    let count: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIPageControl {
        let control = UIPageControl()
        control.currentPageIndicatorTintColor = .label
        control.pageIndicatorTintColor = .tertiaryLabel
        control.addTarget(context.coordinator, action: #selector(Coordinator.pageChanged), for: .valueChanged)
        return control
    }

    func updateUIView(_ control: UIPageControl, context: Context) {
        context.coordinator.onChange = { page in
            withAnimation { self.page = page }
        }
        control.numberOfPages = count
        control.currentPage = page
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIPageControl, context: Context) -> CGSize? {
        uiView.intrinsicContentSize
    }

    @MainActor
    final class Coordinator: NSObject {
        var onChange: (Int) -> Void = { _ in }

        @objc func pageChanged(_ control: UIPageControl) {
            onChange(control.currentPage)
        }
    }
}
