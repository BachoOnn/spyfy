//
//  RoundButton.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct RoundButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { RoundIcon(symbol: symbol) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

struct RoundIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Color(.icon))
            .frame(width: 40, height: 40)
            .background(Circle().fill(.white.opacity(0.06)))
            .overlay(Circle().stroke(.white.opacity(0.1), lineWidth: 1))
    }
}
