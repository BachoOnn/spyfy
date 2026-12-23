//
//  ButtonPosition.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import UIKit

@MainActor
final class ButtonPosition: ObservableObject {
    static let size: CGFloat = 52

    @Published var center: CGPoint
    private weak var window: UIWindow?

    init(window: UIWindow) {
        self.window = window
        let bounds = window.bounds
        center = Self.snapped(CGPoint(x: bounds.maxX, y: bounds.midY + 80), size: CGSize(width: Self.size, height: Self.size),
                              in: bounds, insets: window.safeAreaInsets)
    }

    var frame: CGRect {
        CGRect(x: center.x - Self.size / 2, y: center.y - Self.size / 2, width: Self.size, height: Self.size)
    }

    func snap() {
        guard let window else { return }
        center = Self.snapped(center, size: frame.size, in: window.bounds, insets: window.safeAreaInsets)
    }

    nonisolated static func snapped(_ center: CGPoint, size: CGSize, in bounds: CGRect, insets: UIEdgeInsets) -> CGPoint {
        let margin: CGFloat = 12
        let left = bounds.minX + insets.left + margin + size.width / 2
        let right = bounds.maxX - insets.right - margin - size.width / 2
        let top = bounds.minY + insets.top + margin + size.height / 2
        let bottom = bounds.maxY - insets.bottom - margin - size.height / 2
        return CGPoint(x: center.x < bounds.midX ? left : right, y: min(max(center.y, top), bottom))
    }
}
