//
//  ScreenGraph+Path.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

extension ScreenGraph {
    struct Step: Equatable {
        let name: String
        let kind: ScreenEvent.Kind
    }

    func path(to name: String) -> [Step] {
        guard node(name) != nil else { return [] }
        var steps: [Step] = []
        var screen = name
        var seen: Set<String> = []
        while seen.insert(screen).inserted {
            guard let opened = opener(of: screen) else {
                steps.append(Step(name: screen, kind: .root))
                break
            }
            steps.append(Step(name: screen, kind: opened.kind))
            screen = opened.screen
        }
        return steps.reversed()
    }
}
