//
//  LeakCheck.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// Finds screens that stay in memory after they leave. A screen that was popped or dismissed
/// should be released right away; one that is still alive a moment later is probably leaking.
@MainActor
final class LeakCheck {
    /// A screen that appeared, held weakly so the check itself never keeps it alive.
    private struct Seen {
        let id: UUID
        let name: String
        weak var controller: UIViewController?
        /// The navigation stack the screen was in.
        weak var stack: UINavigationController?
    }

    /// Called when a screen is found leaking, and when a leaking one is released or shown again.
    var onChange: ((_ screen: String, _ isLeaking: Bool) -> Void)?

    private let delay: TimeInterval
    private var seen: [Seen] = []
    private var leaking: [UUID: String] = [:]
    private static var markerKey: UInt8 = 0

    init(delay: TimeInterval = 2) {
        self.delay = delay
    }

    /// How many copies of each screen are still in memory after they left.
    var counts: [String: Int] {
        Dictionary(leaking.values.map { ($0, 1) }, uniquingKeysWith: +)
    }

    func appeared(_ controller: UIViewController, name: String) {
        if let marker = objc_getAssociatedObject(controller, &Self.markerKey) as? ReleaseMarker {
            // Kept on purpose and shown again, so not a leak.
            stopLeaking(marker.id)
            return
        }
        seen.removeAll { $0.controller == nil }
        let marker = ReleaseMarker { [weak self] id in self?.stopLeaking(id) }
        objc_setAssociatedObject(controller, &Self.markerKey, marker, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        seen.append(Seen(id: marker.id, name: name, controller: controller, stack: controller.parent as? UINavigationController))
    }

    /// Looks again after a short delay, when the screen should be gone.
    /// - Parameter dismissed: The whole sheet or full screen closed, not just one page.
    func left(_ controller: UIViewController, dismissed: Bool) {
        // A bottom sheet wrapper leaves on behalf of the screen inside it.
        guard let screen = seen.first(where: { $0.controller === controller })
                ?? seen.first(where: { $0.controller?.parent === controller })
        else { return }
        // Going back to the first page, or closing a sheet with pages inside, only tells the top
        // screen that it left. The others from the same stack left with it.
        let ids = seen.filter { other in
            if other.id == screen.id { return true }
            guard let stack = other.stack, stack === screen.stack, let page = other.controller else { return false }
            return dismissed || !stack.viewControllers.contains(page)
        }.map(\.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            MainActor.assumeIsolated { self?.check(ids) }
        }
    }

    /// Another screen took its place. If its stack no longer has it, as after `setViewControllers`,
    /// it left for good.
    func covered(_ controller: UIViewController) {
        guard let stack = seen.first(where: { $0.controller === controller })?.stack,
              !stack.viewControllers.contains(controller) else { return }
        left(controller, dismissed: false)
    }

    private func check(_ ids: [UUID]) {
        for screen in seen where ids.contains(screen.id) && leaking[screen.id] == nil {
            guard let controller = screen.controller, !Self.isInUse(controller) else { continue }
            leaking[screen.id] = screen.name
            onChange?(screen.name, true)
        }
    }

    private func stopLeaking(_ id: UUID) {
        guard let name = leaking.removeValue(forKey: id) else { return }
        onChange?(name, false)
    }

    /// Whether the app can still show the screen: it is on screen, presented, or part of a
    /// window's screens, such as a page further down a navigation stack or in another tab.
    static func isInUse(_ controller: UIViewController) -> Bool {
        guard let top = ScreenTracker.lineage(of: controller).last else { return false }
        if top.presentingViewController != nil || top.viewIfLoaded?.window != nil { return true }
        // A full screen cover takes the views below it out of the window.
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController === top }
    }
}

/// Attached to a screen, so it is released together with it and can tell when that happens.
private final class ReleaseMarker {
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
