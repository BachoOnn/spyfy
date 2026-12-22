//
//  InfoSheet.swift
//  Spyfy
//
//  Created by BOniani on 21/12/2026.
//

import SwiftUI

/// "How to read the map": what each part of the map means, in plain words.
struct InfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let rows: [(mark: String, kind: ScreenEvent.Kind?, title: String, text: String)] = [
        ("▦", nil, "Tab bar", "Your app's tab bar. Tap a tab to see the screens you opened in it. Grey tabs are ones you haven't opened yet. Other holds screens shown outside the tab bar, such as sign in."),
        ("◉", .root, "First screen", "The screen a tab starts on. Everything below it was opened from it."),
        ("→", .push, "Pushed", "Opened inside a navigation stack. It has a back button, and going back pops it."),
        ("▁", .sheet, "Sheet", "Slid up from the bottom over the screen that opened it. Swipe down or tap close to dismiss it."),
        ("⤢", .fullScreen, "Full screen", "Covered the whole screen. It needs a button to close, there is no swipe down."),
        ("•", nil, "You are here", "The white screen is the one your app is showing right now."),
        ("!", nil, "Didn't close", "A red screen left but is still in memory, so it may be leaking. Tap it to see what to check. A red dot marks its tab."),
        ("2×", nil, "Opened 2 times", "How many times the screen was opened. Coming back to it doesn't count."),
        ("↑", nil, "Continued", "A dashed screen is already on the map further up. It is shown again on top of the screens it opened."),
        ("VC", nil, "Short names", "VC stands for ViewController, so long names fit. Tap a screen to see its full name."),
    ]

    var body: some View {
        NavigationStack {
            List(rows, id: \.title) { row in
                HStack(alignment: .top, spacing: 12) {
                    Text(row.mark)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(row.mark == "!" ? Palette.leak : row.kind.map { Palette.line($0).color } ?? Palette.text)
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 10).fill(row.kind.map(Palette.chip) ?? Palette.bar))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(row.title).font(.system(size: 15, weight: .semibold))
                        Text(row.text).font(.system(size: 14)).foregroundStyle(Palette.secondary)
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(Color(hex: 0x151826))
            }
            .scrollContentBackground(.hidden)
            .background(Color(hex: 0x0B0C10))
            .navigationTitle("How to read the map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .environment(\.colorScheme, .dark)
    }
}
