//
//  ScreenEvent.Kind+Style.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

extension ScreenEvent.Kind {
    var color: Color {
        switch self {
        case .sheet: Color(.kindSheet)
        case .fullScreen: Color(.kindFullScreen)
        default: Color(.kindPush)
        }
    }

    var chipColor: Color {
        switch self {
        case .sheet: Color(.chipSheet)
        case .fullScreen: Color(.chipFullScreen)
        default: Color(.chipPush)
        }
    }

    var lineStyle: StrokeStyle {
        switch self {
        case .sheet: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 6])
        case .fullScreen: StrokeStyle(lineWidth: 3.5, lineCap: .round)
        default: StrokeStyle(lineWidth: 2, lineCap: .round)
        }
    }

    var label: String {
        switch self {
        case .root: "first screen"
        case .sheet: "sheet"
        case .fullScreen: "full screen"
        default: "pushed"
        }
    }

    var mark: String {
        switch self {
        case .root: "◉"
        case .sheet: "▁"
        case .fullScreen: "⤢"
        default: "→"
        }
    }
}
