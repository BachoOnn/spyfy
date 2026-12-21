//
//  SpyfyDemoApp.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import Spyfy
import SwiftUI

/// A tiny app that shows every kind of screen change Spyfy tracks:
/// push, pop, sheet, full screen cover, dismiss and tab switch, in SwiftUI and UIKit.
///
/// Launch it with the `-autoplay` argument to run through all of them on its own.
@main
struct SpyfyDemoApp: App {
    @StateObject private var demo = Demo()

    init() {
        Spyfy.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(demo)
                .task {
                    if ProcessInfo.processInfo.arguments.contains("-autoplay") {
                        await Autoplay.run(demo)
                    }
                }
        }
    }
}

/// Shared state, so both a person and `Autoplay` can drive the app.
@MainActor
final class Demo: ObservableObject {
    enum Tab { case swiftUI, uiKit }

    @Published var tab = Tab.swiftUI
    @Published var path: [String] = []
    @Published var showsSheet = false
    @Published var showsCover = false
    @Published var showsPicker = false
    @Published var receipt: URL?
    weak var uiKitNavigation: UINavigationController?
}

struct RootView: View {
    @EnvironmentObject private var demo: Demo

    var body: some View {
        TabView(selection: $demo.tab) {
            SwiftUITab()
                .tabItem { Label("SwiftUI", systemImage: "swift") }
                .tag(Demo.Tab.swiftUI)
            UIKitTab()
                .ignoresSafeArea()
                .tabItem { Label("UIKit", systemImage: "square.stack") }
                .tag(Demo.Tab.uiKit)
        }
    }
}
