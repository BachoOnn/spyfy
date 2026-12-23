//
//  View+Spyfy.swift
//  Spyfy
//
//  Created by BOniani on 24/11/2026.
//

import SwiftUI

public extension View {
    /// Names this SwiftUI screen in Spyfy. Put it on the root view of the screen.
    ///
    /// SwiftUI often hides a screen's real type (for example behind `AnyView`), so
    /// screens without this modifier may show up as "Unnamed SwiftUI screen".
    @MainActor
    func spyfy(_ name: String) -> some View {
        onAppear { ScreenTracker.shared.tag(name) }
    }
}
