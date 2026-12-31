# PokéDex - SwiftUI Pokémon Information App

A native SwiftUI app for iPhone and iPad to browse all 1025 Pokémon and keep your favorites. Available in English and Spanish.

## 🚀 Features

- **Complete Pokédex**: Types, base statistics, category, description, abilities, height, weight and region of all 1025 Pokémon
- **Evolutions**: The whole evolution line of each Pokémon, with how each one evolves and a link to it
- **Home**: Pokémon of the day, favorites, regions and types
- **Type chart**: Strengths and weaknesses of each type, attacking and defending
- **Natures**: The statistic that each nature raises and lowers
- **Search**: Find a Pokémon in the Pokédex by its English or Spanish name
- **Captures**: Mark the Pokémon you have caught in each game, with its own Pokédex or the national one
- **Favorites**: Saved on the device and kept when the app is updated
- **Appearance**: Follows the system theme, or a light or dark mode of your choice
- **Liquid Glass**: Used on iOS 26 and later
- **Free**: No ads and no in-app purchases

## 📶 Offline Use

The data of every Pokémon is included in the app, so it works without a connection from the first launch.

Artwork and region maps are downloaded the first time they are shown. After that they are saved on the device and also work offline, although iOS can remove them if it needs space.

## 🎯 Requirements

- iOS or iPadOS 18.2+
- Xcode 26.0+

There are no external dependencies.

## 🔧 Installation

1. Clone the repository:
```bash
git clone https://github.com/rustin14/pokedex-ios.git
```

2. Open the project in Xcode:
```bash
cd pokedex-ios
open PokedexiOS.xcodeproj
```

3. Build and run the project (⌘ + R)

## 🏗 Architecture

The app follows the **MVVM (Model-View-ViewModel)** pattern:

- **Models**: Core Data entities and the structures that decode the bundled JSON
- **Views**: SwiftUI views
- **ViewModels**: Observable objects that use Combine to publish the state of each screen
- **Data**: Core Data stack, import of the bundled JSON, and image download and storage

Screens read the Pokédex from Core Data, which is filled from `PokedexiOS/Assets/pokedex.json`. The data of Pokémon Champions is read directly from `PokedexiOS/Assets/champions.json`. The reasons are in [docs/adr](docs/adr), and the terms used in the project are in [GLOSSARY.md](GLOSSARY.md) (both in Spanish).

## 📊 Data Source

The bundled JSON is completed with data from [PokéAPI](https://pokeapi.co) during development. The app never calls it. To update the data:

```bash
python3 scripts/update_pokedex.py
```

Then increase `PokemonImportService.currentVersion`, so existing installations import the changes.

The data of Pokémon Champions (`champions.json`) is generated from [Pokémon Showdown](https://github.com/smogon/pokemon-showdown), through [@pkmn/mods](https://github.com/pkmn/ps), and from PokéAPI. The versions are fixed in `scripts/champions`. It needs Node, and nothing it installs goes into the app:

```bash
cd scripts/champions && npm ci --ignore-scripts && npm run generate
```

The licenses are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## 🧪 Tests

Run the unit and UI tests in Xcode with ⌘ + U.

*Built with ❤️ and Swift*
