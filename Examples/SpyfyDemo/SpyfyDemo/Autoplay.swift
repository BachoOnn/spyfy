//
//  Autoplay.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import UIKit

/// Walks through every kind of screen change, one step at a time, so the console
/// output can be checked without tapping. Started by the `-autoplay` launch argument.
@MainActor
enum Autoplay {
    private static var started = false

    static func run(_ demo: Demo) async {
        // `.task` runs again whenever the root view reappears, but the walkthrough should run once.
        guard !started else { return }
        started = true
        let steps: [(String, () -> Void)] = [
            ("push ArticleView", { demo.path.append("article") }),
            ("pop ArticleView", { demo.path.removeAll() }),
            ("sheet ComposeView", { demo.showsSheet = true }),
            ("dismiss ComposeView", { demo.showsSheet = false }),
            ("full screen PlayerView", { demo.showsCover = true }),
            ("dismiss PlayerView", { demo.showsCover = false }),
            ("cover with a stack AccountPickerView", { demo.showsPicker = true }),
            ("dismiss AccountPickerView", { demo.showsPicker = false }),
            ("file preview QLPreviewController", { demo.receipt = Receipt.url }),
            ("dismiss QLPreviewController", { demo.receipt = nil }),
            ("tab to UIKit", { demo.tab = .uiKit }),
            ("push MessageViewController", { demo.uiKitNavigation?.pushViewController(MessageViewController(), animated: true) }),
            ("pop MessageViewController", { demo.uiKitNavigation?.popViewController(animated: true) }),
            ("sheet FiltersViewController", { demo.uiKitNavigation?.present(UINavigationController(rootViewController: FiltersViewController()), animated: true) }),
            ("dismiss FiltersViewController", { demo.uiKitNavigation?.dismiss(animated: true) }),
            ("full screen CameraViewController", {
                let camera = CameraViewController()
                camera.modalPresentationStyle = .fullScreen
                demo.uiKitNavigation?.present(camera, animated: true)
            }),
            ("dismiss CameraViewController", { demo.uiKitNavigation?.dismiss(animated: true) }),
            ("bottom sheet AmountViewController", {
                demo.uiKitNavigation?.present(BottomSheetContainer(content: AmountViewController()), animated: true)
            }),
            ("dismiss AmountViewController", { demo.uiKitNavigation?.dismiss(animated: true) }),
            ("sign out", { Session.signOut(from: demo.uiKitNavigation?.view) }),
            ("sign in", { Session.signIn(from: UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController?.view) }),
            ("tab to SwiftUI", { demo.tab = .swiftUI }),
        ]
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        for (name, step) in steps {
            print("🎬 step: \(name)")
            step()
            try? await Task.sleep(nanoseconds: 1_200_000_000)
        }
        print("🎬 autoplay done")
    }
}
