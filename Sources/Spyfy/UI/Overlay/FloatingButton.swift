//
//  FloatingButton.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct FloatingButton: View {
    @ObservedObject var position: ButtonPosition
    let action: () -> Void

    @State private var dragStart: CGPoint?

    var body: some View {
        Image(systemName: "point.3.connected.trianglepath.dotted")
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(Color(.accent))
            .frame(width: ButtonPosition.size, height: ButtonPosition.size)
            .background(Circle().fill(Color(.bar)))
            .overlay(Circle().stroke(Color(.accentBorder), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
            .contentShape(Circle())
            .onTapGesture(perform: action)
            .gesture(drag)
            .position(position.center)
            .accessibilityElement()
            .accessibilityLabel("Open the Spyfy screen map")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { drag in
                let start = dragStart ?? position.center
                dragStart = start
                position.center = CGPoint(x: start.x + drag.translation.width, y: start.y + drag.translation.height)
            }
            .onEnded { _ in
                dragStart = nil
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { position.snap() }
            }
    }
}
