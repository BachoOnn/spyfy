//
//  ReleaseMarker.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import Foundation

/// Attached to a screen, so it is released together with it and can tell when that happens.
final class ReleaseMarker {
    let id = UUID()
    private let onRelease: @MainActor (UUID) -> Void

    init(onRelease: @escaping @MainActor (UUID) -> Void) {
        self.onRelease = onRelease
    }

    deinit {
        // A screen can be released on any thread.
        DispatchQueue.main.async { [id, onRelease] in
            MainActor.assumeIsolated { onRelease(id) }
        }
    }
}
