//
//  Publisher+Search.swift
//  PokedexiOS
//

import Combine
import Foundation

extension Publisher where Output == String, Failure == Never {
    /// Trims the typed text and delays it while typing. Clearing the search applies immediately.
    func searchQuery(debounce: DispatchQueue.SchedulerTimeType.Stride) -> AnyPublisher<String, Never> {
        map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .removeDuplicates()
            .map { query -> AnyPublisher<String, Never> in
                guard !query.isEmpty else {
                    return Just(query).eraseToAnyPublisher()
                }
                return Just(query)
                    .delay(for: debounce, scheduler: DispatchQueue.main)
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .eraseToAnyPublisher()
    }
}
