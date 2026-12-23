//
//  ScreenGraph+Search.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

extension ScreenGraph {
    /// Names that start with the query come first.
    func search(_ query: String) -> [Node] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let hits = nodes.filter { $0.name.range(of: query, options: .caseInsensitive) != nil }
        let starts = hits.filter { $0.name.lowercased().hasPrefix(query.lowercased()) }
        return starts + hits.filter { !starts.contains($0) }
    }
}
