//
//  ChampionsDataStore.swift
//  PokedexiOS
//

import Foundation

protocol ChampionsDataProviding: Sendable {
    func data() async throws -> ChampionsData
}

/// Reads the bundled file the first time it's needed, outside the main thread, and keeps it.
actor ChampionsDataStore: ChampionsDataProviding {
    private let read: @Sendable () throws -> ChampionsData
    private var stored: ChampionsData?

    init(read: @escaping @Sendable () throws -> ChampionsData = { try load("champions.json") }) {
        self.read = read
    }

    func data() throws -> ChampionsData {
        if let stored {
            return stored
        }
        let data = try read()
        stored = data
        return data
    }
}
