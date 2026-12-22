//
//  Spyfy.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import Foundation

/// Entry point for Spyfy: watches every screen your app shows and how it got there.
///
/// Spyfy only runs in `DEBUG` builds, unless ``enableOutsideDebug()`` lets it run in a
/// test build such as one from TestFlight. Otherwise every call here is a no-op.
public enum Spyfy {
    /// The library version.
    public static let version = "1.0.0"

    static let lock = NSLock()
    static var allowsOutsideDebug = false

    /// Starts watching screen transitions and shows a floating button that opens the screen map.
    /// Call it once, in your app's entry point: your `App` init or
    /// `application(_:didFinishLaunchingWithOptions:)`.
    public static func start() {
        guard isEnabled else { return }
        _ = ViewControllerSwizzle.install
        Task { @MainActor in Overlay.install() }
    }

    /// Lets Spyfy run outside `DEBUG` builds. Call it before ``start()``, and only in
    /// internal test builds. Apps installed from the App Store never run Spyfy, even with this on.
    public static func enableOutsideDebug() {
        lock.withLock { allowsOutsideDebug = true }
    }

    /// Every screen event recorded so far, oldest first.
    @MainActor public static var events: [ScreenEvent] {
        ScreenTracker.shared.events
    }

    /// Called on the main thread for every new screen event.
    @MainActor public static var onEvent: ((ScreenEvent) -> Void)? {
        get { ScreenTracker.shared.onEvent }
        set { ScreenTracker.shared.onEvent = newValue }
    }

    /// Whether Spyfy prints each event to the console. On by default.
    @MainActor public static var logsToConsole: Bool {
        get { ScreenTracker.shared.logsToConsole }
        set { ScreenTracker.shared.logsToConsole = newValue }
    }

    static var isEnabled: Bool {
        #if DEBUG
        return true
        #elseif targetEnvironment(simulator)
        // Its receipt looks like the App Store's.
        return lock.withLock { allowsOutsideDebug }
        #else
        return lock.withLock { allowsOutsideDebug } && !isFromAppStore(
            hasProfile: Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") != nil,
            receiptName: Bundle.main.appStoreReceiptURL?.lastPathComponent
        )
        #endif
    }

    /// Builds from Xcode, ad hoc and enterprise carry a provisioning profile, and TestFlight
    /// names its receipt `sandboxReceipt`. What is left came from the App Store.
    static func isFromAppStore(hasProfile: Bool, receiptName: String?) -> Bool {
        !hasProfile && receiptName == "receipt"
    }
}
