//
//  SwiftUIScreens.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import QuickLook
import Spyfy
import SwiftUI

struct SwiftUITab: View {
    @EnvironmentObject private var demo: Demo

    var body: some View {
        NavigationStack(path: $demo.path) {
            HomeView()
                .navigationDestination(for: String.self) { _ in ArticleView() }
        }
        .sheet(isPresented: $demo.showsSheet) { ComposeView() }
        .fullScreenCover(isPresented: $demo.showsCover) { PlayerView() }
        .fullScreenCover(isPresented: $demo.showsPicker) {
            NavigationStack { AccountPickerView() }
        }
        .quickLookPreview($demo.receipt)
    }
}

struct HomeView: View {
    @EnvironmentObject private var demo: Demo

    var body: some View {
        List {
            Button("Push an article") { demo.path.append("article") }
            Button("Open a sheet") { demo.showsSheet = true }
            Button("Open full screen") { demo.showsCover = true }
            Button("Pick an account") { demo.showsPicker = true }
            Button("Preview a receipt") { demo.receipt = Receipt.url }
        }
        .navigationTitle("Home")
        .spyfy("HomeView")
    }
}

struct ArticleView: View {
    var body: some View {
        Text("An article. Use the back button to pop.")
            .padding()
            .navigationTitle("Article")
    }
}

struct ComposeView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("A sheet. Swipe down or tap Close.")
            Button("Close") { dismiss() }
        }
    }
}

/// A full screen cover with its own navigation stack, and no `.spyfy` tag.
struct AccountPickerView: View {
    @EnvironmentObject private var demo: Demo

    var body: some View {
        List {
            NavigationLink("Business account") { Text("Account details").navigationTitle("Account") }
            Button("Close") { demo.showsPicker = false }
        }
        .navigationTitle("Select account")
    }
}

struct PlayerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("A full screen cover.")
            Button("Close") { dismiss() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .foregroundStyle(.white)
        .spyfy("PlayerView")
    }
}
