//
//  TypeNode.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

/// A type name split into its parts: `A.Card<B.Row>` is `A.Card` with one argument.
struct TypeNode: Equatable {
    let name: String
    let arguments: [TypeNode]

    init(name: String, arguments: [TypeNode] = []) {
        self.name = name
        self.arguments = arguments
    }

    init(parsing reflectedName: String) {
        // Types declared inside a function read `MyApp.(unknown context at $1a2b).Name`.
        let text = Array(reflectedName.replacingOccurrences(
            of: #"\(unknown context at \$[0-9a-f]+\)\."#, with: "", options: .regularExpression
        ))
        var index = 0
        self.init(reading: text, at: &index)
    }

    private init(reading text: [Character], at index: inout Int) {
        var name = ""
        var arguments: [TypeNode] = []
        var parentheses = 0
        while index < text.count {
            let character = text[index]
            if parentheses == 0 {
                if character == "<" {
                    index += 1
                    arguments.append(TypeNode(reading: text, at: &index))
                    while index < text.count, text[index] == "," {
                        index += 1
                        arguments.append(TypeNode(reading: text, at: &index))
                    }
                    index += 1
                    continue
                }
                let isArrow = character == ">" && name.last == "-"
                if character == "," || character == ">", !isArrow { break }
            }
            if character == "(" { parentheses += 1 }
            if character == ")" { parentheses -= 1 }
            name.append(character)
            index += 1
        }
        self.init(name: name.trimmingCharacters(in: .whitespaces), arguments: arguments)
    }
}
