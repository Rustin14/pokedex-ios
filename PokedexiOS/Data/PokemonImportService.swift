//
//  PokemonImportService.swift
//  PokedexiOS
//

import Combine
import Foundation
import os

enum PokemonImportStatus {
    case notStarted
    case inProgress
    case completed
    case failed
}

@MainActor
protocol PokemonImporting: AnyObject {
    var status: PokemonImportStatus { get }
    var statusPublisher: AnyPublisher<PokemonImportStatus, Never> { get }

    func startImport()
}

/// Runs the bundled data import and keeps its status, so screens created later can still read it.
@MainActor
final class PokemonImportService: PokemonImporting {
    typealias ImportOperation = (@escaping (Result<Int, Error>) -> Void) -> Void

    static let versionKey = "pokemonDataImportVersion"
    static let currentVersion = 7

    @Published private(set) var status: PokemonImportStatus

    var statusPublisher: AnyPublisher<PokemonImportStatus, Never> {
        $status.eraseToAnyPublisher()
    }

    private let userDefaults: UserDefaults
    private let importOperation: ImportOperation
    private let logger = Logger(subsystem: "PokedexiOS", category: "Import")

    init(
        userDefaults: UserDefaults = .standard,
        importOperation: @escaping ImportOperation = { completion in
            PokemonDataImporter.importData(from: "pokedex.json", completion: completion)
        }
    ) {
        self.userDefaults = userDefaults
        self.importOperation = importOperation
        let isCurrent = userDefaults.integer(forKey: Self.versionKey) >= Self.currentVersion
        status = isCurrent ? .completed : .notStarted
    }

    func importIfNeeded() {
        guard status == .notStarted else {
            return
        }
        startImport()
    }

    func startImport() {
        guard status != .inProgress else {
            return
        }

        status = .inProgress
        importOperation { result in
            Task { @MainActor in
                self.finishImport(with: result)
            }
        }
    }

    private func finishImport(with result: Result<Int, Error>) {
        switch result {
        case .success:
            userDefaults.set(Self.currentVersion, forKey: Self.versionKey)
            status = .completed
            NotificationCenter.default.post(name: .pokemonDataImportDidFinish, object: nil)
        case .failure(let error):
            logger.error("Pokémon import failed: \(error.localizedDescription)")
            status = .failed
        }
    }
}
