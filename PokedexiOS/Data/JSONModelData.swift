//
//  JSONModelData.swift
//  PokedexiOS
//
//  Created by Gabriel Flores on 28/03/25.
//

import Foundation

/// Decodes a bundled JSON file. Throws if the file is missing or damaged.
func load<T: Decodable>(_ filename: String, in bundle: Bundle = .main) throws -> T {
    guard let file = bundle.url(forResource: filename, withExtension: nil) else {
        throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: filename])
    }

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try decoder.decode(T.self, from: Data(contentsOf: file))
}
