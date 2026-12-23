//
//  LeakCheck.swift
//  Spyfy
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

@MainActor
final class LeakCheck {
    private struct Seen {
        let id: UUID
        let name: String
        weak var controller: UIViewController?
        weak var stack: UINavigationController?
    }

    /// Also called when a leaking screen is released or shown again.
    var onChange: ((_ screen: String, _ isLeaking: Bool) -> Void)?

    private let delay: TimeInterval
    private var seen: [Seen] = []
    private var leaking: [UUID: String] = [:]
    private static var markerKey: UInt8 = 0

    init(delay: TimeInterval = 2) {
        self.delay = delay
    }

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

    /// - Parameter dismissed: The whole sheet or full screen closed, not just one page.
    func left(_ controller: UIViewController, dismissed: Bool) {
        // A bottom sheet wrapper leaves on behalf of the screen inside it.
        guard let screen = seen.first(where: { $0.controller === controller })
                ?? seen.first(where: { $0.controller?.parent === controller })
        else { return }
        // UIKit only tells the top screen that it left. The others in its stack left with it.
        let ids = seen.filter { other in
            if other.id == screen.id { return true }
            guard let stack = other.stack, stack === screen.stack, let page = other.controller else { return false }
            return dismissed || !stack.viewControllers.contains(page)
        }.map(\.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            MainActor.assumeIsolated { self?.check(ids) }
        }
    }

    /// A page replaced by `setViewControllers` is covered, but gone from its stack.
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

    /// Whether the app can still show the screen, such as a page further down a stack.
    static func isInUse(_ controller: UIViewController) -> Bool {
        let top = controller.outermostContainer
        if top.presentingViewController != nil || top.viewIfLoaded?.window != nil { return true }
        // A full screen cover takes the views below it out of the window.
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController === top }
    }
}
