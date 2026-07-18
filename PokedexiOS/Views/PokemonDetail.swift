//
//  PokemonDetail.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import SwiftUI

struct PokemonDetail: View {
    // MARK: Properties
    @ObservedObject var viewModel: PokemonDetailViewModel
    
    // MARK: States
    @State var isFavorite: Bool = false
    
    init(viewModel: PokemonDetailViewModel) {
        self.viewModel = viewModel
    }
    
    // MARK:
    var body: some View {
        ScrollView {
            if let mapImage: UIImage = viewModel.mapImage {
                Image(uiImage: mapImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 275)
                        .opacity(0.75)
                        .padding(10)
            } else {
                SkeletonView(height: 275)
            }
            
            CircleAsyncImage(imageUrl: viewModel.pokemon.images?.hiresURL ?? .empty)
            
            PokemonInformationView(
                pokemon: viewModel.pokemon,
                baseStatistics: viewModel.baseStatistics
            )
                .padding([.horizontal, .top])
        
            Spacer()
        }
        .navigationTitle(viewModel.pokemon.name?.english ?? .empty)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        viewModel.toggleFavorite()
                        isFavorite = viewModel.pokemon.isFavorite
                    }
                }) {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .foregroundStyle(isFavorite ? .red : .gray)
                        .scaleEffect(isFavorite ? 1.2 : 1.0)
                }
            }
        }
        .onAppear {
            isFavorite = viewModel.pokemon.isFavorite
        }
    }

}

struct CircleAsyncImage: View {
    // MARK: Properties
    let imageUrl: String
    
    // MARK: App Storage
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @AppStorage("isSystemTheme") private var isSystemTheme: Bool = false
    @Environment(\.colorScheme) var systemColorScheme
    
    var body: some View {
        AsyncImage(url: URL(string: imageUrl)) { result in
            result.image?
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(20)
        }
        .frame(width: 180, height: 180)
        .background(isSystemTheme ? (systemColorScheme == .dark ? .black : .white) : (isDarkMode ? .black : .white))
        .clipShape(.circle)
        .offset(y: -130)
        .padding(.bottom, -180)
    }
}

struct PokemonInformationView: View {
    let pokemon: Pokemon
    let baseStatistics: [PokemonDetailViewModel.Statistic]
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(pokemon.name?.english ?? .empty)
                .font(.title)
            
            HStack {
                if let types: Set<PokemonType> = pokemon.type as? Set<PokemonType> {
                    HStack(spacing: 8) {
                        ForEach(Array(types), id: \.self) { type in
                            Text(type.typeName ?? .empty)
                        }
                    }
                }
                
                Spacer()
                Text(pokemon.region ?? .empty)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            
            Divider()
            
            Text(pokemon.species ?? .empty)
                .font(.title2)
            Text(pokemon.pokemonDescription ?? .empty)

            if !baseStatistics.isEmpty {
                Divider()

                Text("Base Statistics")
                    .font(.title)
                    .padding(.bottom, 5)

                VStack(spacing: 8) {
                    ForEach(baseStatistics) { statistic in
                        BaseStatisticRow(statistic: statistic)
                    }
                }
            }

        }
        .padding()
    }
}

private struct BaseStatisticRow: View {
    let statistic: PokemonDetailViewModel.Statistic

    private var progress: Double {
        min(max(Double(statistic.value) / 255, 0), 1)
    }

    private var barColor: Color {
        switch statistic.value {
        case ..<50:
            return .red
        case ..<90:
            return .orange
        case ..<120:
            return .yellow
        default:
            return .green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(statistic.title)
                .font(.headline)

            HStack(spacing: 12) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(.secondary.opacity(0.2))

                        Capsule()
                            .fill(barColor)
                            .frame(width: geometry.size.width * progress)
                    }
                }
                .frame(height: 10)
                .accessibilityHidden(true)

                Text(statistic.value, format: .number)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .frame(minWidth: 32, alignment: .trailing)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(statistic.title))
        .accessibilityValue(Text(statistic.value, format: .number))
    }
}
