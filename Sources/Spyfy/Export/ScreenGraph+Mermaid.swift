//
//  ScreenGraph+Mermaid.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import Foundation

extension ScreenGraph {
    /// The map as a Mermaid flowchart, which GitHub and many editors draw from plain text.
    /// - Parameters:
    ///   - titles: The tab name of each section's first screen.
    ///   - leaks: Screens still in memory after they left. They are drawn in red.
    func mermaid(titles: [String: String] = [:], leaks: Set<String> = []) -> String {
        let ids = Dictionary(uniqueKeysWithValues: nodes.enumerated().map { ($1.name, "s\($0)") })
        var lines = ["flowchart TD"]
        for (index, section) in sections.enumerated() {
            let title = titles[section]
            if let title { lines.append("    subgraph t\(index)[\"\(Self.escaped(title))\"]") }
            for node in nodes where node.section == section {
                lines.append("    \(ids[node.name]!)[\"\(Self.escaped(node.name))\"]")
            }
            if title != nil { lines.append("    end") }
        }
        for edge in edges {
            guard let from = ids[edge.from], let to = ids[edge.to] else { continue }
            let arrow: String
            switch edge.kind {
            case .sheet: arrow = "-.->|sheet|"
            case .fullScreen: arrow = "==>|full screen|"
            default: arrow = "-->|pushed|"
            }
            lines.append("    \(from) \(arrow) \(to)")
        }
        let red = nodes.filter { leaks.contains($0.name) }.compactMap { ids[$0.name] }
        if !red.isEmpty {
            lines.append("    classDef leak fill:#ffe3e3,stroke:#e03131,color:#c92a2a")
            lines.append("    class \(red.joined(separator: ",")) leak")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Mermaid reads quotes and angle brackets in names as its own syntax.
    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "#", with: "#35;")
            .replacingOccurrences(of: "\"", with: "#quot;")
            .replacingOccurrences(of: "<", with: "#lt;")
            .replacingOccurrences(of: ">", with: "#gt;")
    }
}
