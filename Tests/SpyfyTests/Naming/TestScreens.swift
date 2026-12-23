//
//  TestScreens.swift
//  SpyfyTests
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct PaymentView: View {
    var body: some View { Text("Pay") }
}

struct SheetHeader: View {
    var body: some View { Text("Header") }
}

struct CardView: View {
    var body: some View { Text("Card") }
}

/// A shared sheet, as many apps have: the same frame around each sheet's own content.
struct SharedSheet<Content: View, Header: View>: View {
    let header: Header
    let content: () -> Content
    var body: some View { VStack { header; content() } }
}

struct RowList<Row: View>: View {
    let content: (Int) -> Row
    var body: some View { List(0..<2, id: \.self) { content($0) } }
}

struct AccountsView: View {
    var body: some View { Text("Accounts").navigationTitle("Accounts") }
}

final class CardViewController: UIViewController {}
final class SheetWrapper: UIViewController {}
final class SheetHost<Content: View>: UIHostingController<Content> {}
