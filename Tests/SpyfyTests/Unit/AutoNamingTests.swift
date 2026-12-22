//
//  AutoNamingTests.swift
//  SpyfyTests
//
//  Created by BOniani on 21/12/2026.
//

import QuickLook
import SwiftUI
import XCTest
@testable import Spyfy

private struct PaymentView: View {
    var body: some View { Text("Pay") }
}

private struct SheetHeader: View {
    var body: some View { Text("Header") }
}

private struct CardView: View {
    var body: some View { Text("Card") }
}

/// A shared sheet, as many apps have: the same frame around each sheet's own content.
private struct SharedSheet<Content: View, Header: View>: View {
    let header: Header
    let content: () -> Content
    var body: some View { VStack { header; content() } }
}

private struct RowList<Row: View>: View {
    let content: (Int) -> Row
    var body: some View { List(0..<2, id: \.self) { content($0) } }
}

private struct AccountsView: View {
    var body: some View { Text("Accounts").navigationTitle("Accounts") }
}

private final class CardViewController: UIViewController {}
private final class SheetWrapper: UIViewController {}
private final class SheetHost<Content: View>: UIHostingController<Content> {}

final class AutoNamingTests: XCTestCase {
    func testAppTypeSkipsSwiftUIWrappers() {
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.ProfileView, SwiftUI._PaddingLayout>"), "ProfileView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.UIHostingController<MyApp.Settings.ListView>"), "Settings.ListView")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.AnyViewStorage<SwiftUI._ViewModifier_Content<MyApp.Sheet>>"), "Sheet")
        XCTAssertEqual(ScreenName.appType(in: "MyApp.(unknown context at $10a4c).LocalView"), "LocalView")
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.UIHostingController<SwiftUI.AnyView>"))
        XCTAssertNil(ScreenName.appType(in: "Swift.Optional<SwiftUI.Text>"))
    }

    @MainActor
    func testViewInsideSeveralAnyViewsIsFound() {
        // Apps often wrap a sheet's content in their own AnyView, inside SwiftUI's.
        let nested = AnyView(AnyView(PaymentView()).environment(\.locale, Locale(identifier: "en")).padding())
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: AnyView(nested))), "PaymentView")
    }

    @MainActor
    func testViewBehindAnIfIsFound() {
        // SwiftUI's sheets hold their content behind an `if`, as `_ConditionalContent`.
        @ViewBuilder func content(_ shown: Bool) -> some View {
            if shown { AnyView(AnyView(PaymentView()).padding()) } else { AnyView(Text("None")) }
        }
        let host = UIHostingController(rootView: AnyView(content(true).environment(\.locale, Locale(identifier: "en"))))
        XCTAssertEqual(ScreenTracker.swiftUIName(of: host), "PaymentView")
    }

    @MainActor
    func testSharedSheetLayoutIsNamedByItsContent() {
        // A shared bottom sheet layout: the same header, then each sheet's own content.
        let sheet = AnyView(ScrollView { VStack { SheetHeader(); AnyView(PaymentView()) } }.padding())
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: sheet)), "PaymentView")

        let noSlot = AnyView(VStack { SheetHeader(); Text("Plain") })
        XCTAssertNil(ScreenTracker.swiftUIName(of: UIHostingController(rootView: noSlot)), "the header isn't the screen")
    }

    @MainActor
    func testSplitViewIsNamedAfterTheScreenHoldingIt() {
        let page = UIHostingController(rootView: Text("Sidebar"))
        let stack = UINavigationController(rootViewController: page)
        let split = UISplitViewController()
        split.addChild(stack)
        let owner = UIHostingController(rootView: AnyView(AccountsView()))
        owner.addChild(split)
        XCTAssertEqual(ScreenTracker.stackOwnerName(of: page), "AccountsView")
    }

    @MainActor
    func testSharedContainerIsNamedByItsContent() {
        func name(_ view: some View) -> String? {
            ScreenTracker.swiftUIName(of: UIHostingController(rootView: AnyView(view.padding())))
        }
        XCTAssertEqual(name(SharedSheet(header: SheetHeader(), content: { PaymentView().padding() })), "PaymentView")
        let card: CardView? = CardView()
        XCTAssertEqual(name(SharedSheet(header: EmptyView(), content: { card })), "CardView")
        XCTAssertEqual(name(SharedSheet(header: SheetHeader(), content: { VStack { Text("Plain") } })), "SharedSheet",
                       "content without a name of its own")
        XCTAssertEqual(name(RowList(content: { _ in CardView() })), "RowList", "a row isn't the screen")
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(
            rootView: SharedSheet(header: EmptyView(), content: { CardView() }))), "CardView")
    }

    @MainActor
    func testPartsOfAScreenDontNameIt() {
        // A plain stack holding the app's views isn't named after the first view in it.
        let stack = AnyView(VStack { PaymentView(); Text("Total") })
        XCTAssertNil(ScreenTracker.swiftUIName(of: UIHostingController(rootView: stack)))
    }

    func testOnlyTheScreensOwnPlaceGivesTheName() {
        XCTAssertEqual(ScreenName.appType(in: "MyApp.(unknown context at $1f).Card<Swift.Int>"), "Card")
        XCTAssertNil(ScreenName.appType(in: "Swift.Optional<MyApp.Store>"))
        XCTAssertNil(ScreenName.ownType(in: "(MyApp.Header, SwiftUI.AnyView)"), "a tuple isn't a type of the app")
        // Environment objects and modifiers belong to the screen, they aren't it.
        let env = "SwiftUI._EnvironmentKeyWritingModifier<Swift.Optional<MyApp.Navigator>>"
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.ModifiedContent<SwiftUI.AnyView, \(env)>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.Pay, \(env)>"), "Pay")
        // Nor is the first view inside a stack.
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.VStack<SwiftUI.TupleView<(MyApp.Row, SwiftUI.Text)>>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.NavigationStack<SwiftUI.NavigationPath, MyApp.Accounts>"), "Accounts")
    }

    func testPushedPagesAndLazyRootsAreNamed() {
        let page = "SwiftUI.ModifiedContent<SwiftUI.ParameterizedLazyView<Swift.String, MyApp.Article>, SwiftUI.ReadDestinationsModifier>"
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.AnyViewStorage<\(page)>"), "Article")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.UIHostingController<SwiftUI.LazyView<MyApp.Root>>"), "Root")
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.Group<MyApp.Root>"), "Root")
    }

    func testIfElseIsLeftToTheLiveView() {
        XCTAssertNil(ScreenName.appType(in: "SwiftUI._ConditionalContent<MyApp.Home, MyApp.Login>"))
    }

    @MainActor
    func testShownBranchOfAnIfNamesTheScreen() {
        @ViewBuilder func content(_ loggedIn: Bool) -> some View {
            if loggedIn { CardView() } else { PaymentView() }
        }
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: content(false))), "PaymentView")
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: content(true))), "CardView")
    }

    func testTypeNamesWithFunctionsAndTuplesParse() {
        let node = ScreenName.parse("SwiftUI.ModifiedContent<MyApp.Pay, MyApp.Tap<(Swift.Int, Swift.Int) -> Swift.Bool>>")
        XCTAssertEqual(node.arguments.count, 2)
        XCTAssertEqual(node.arguments[1].arguments.first?.name, "(Swift.Int, Swift.Int) -> Swift.Bool")
    }

    func testAppsOwnHostingControllerIsNamedAfterItsContent() {
        let wrapper = "Common.SheetHost<SwiftUI.ModifiedContent<MyApp.Transfer, SwiftUI._EnvironmentKeyWritingModifier<Swift.Optional<Common.Handler>>>>"
        XCTAssertEqual(ScreenName.appType(inController: wrapper), "Transfer")
        XCTAssertNil(ScreenName.appType(inController: "Common.SheetHost<SwiftUI.AnyView>"))
    }

    @MainActor
    func testGenericHostingSubclassIsAHostAndShowsItsView() {
        let sheet = SheetHost(rootView: AnyView(PaymentView()).environment(\.locale, Locale(identifier: "en")))
        XCTAssertTrue(ScreenTracker.isHosting(sheet))
        XCTAssertFalse(ScreenTracker.isHosting(CardViewController()))
        XCTAssertEqual(ScreenTracker.swiftUIName(of: sheet), "PaymentView", "found inside AnyView in a subclass")

        // Presented inside a panel that holds it as its only child, as bottom sheet libraries do.
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }
        let panel = SheetWrapper()
        panel.addChild(sheet)
        panel.view.addSubview(sheet.view)
        sheet.didMove(toParent: panel)
        base.present(panel, animated: false)
        XCTAssertTrue(ScreenTracker.wrappedContent(of: panel) === sheet)
        XCTAssertFalse(ScreenTracker.isScreen(sheet), "the panel is the screen, not its content")
        base.dismiss(animated: false)
    }

    func testPresentedViewDoesNotNameTheScreenBelow() {
        let sheet = "SwiftUI.(unknown context at $1ca6).SheetPresentationModifier<SwiftUI.Item, MyApp.Sheet, SwiftUI.Anchor>"
        XCTAssertNil(ScreenName.appType(in: "SwiftUI.ModifiedContent<SwiftUI.Text, \(sheet)>"))
        XCTAssertEqual(ScreenName.appType(in: "SwiftUI.ModifiedContent<MyApp.Home, \(sheet)>"), "Home")
    }

    @MainActor
    func testFirstScreenOfAStackIsNamedByWhatHoldsTheStack() {
        // `.fullScreenCover { NavigationStack { AccountsView() } }`: SwiftUI presents a hosting
        // controller holding a navigation controller, whose first screen hides AccountsView.
        let owner = UIHostingController(rootView: AnyView(AccountsView()))
        let screen = UIHostingController(rootView: AnyView(Text("hidden")))
        let stack = UINavigationController(rootViewController: screen)
        owner.addChild(stack)
        stack.didMove(toParent: owner)

        XCTAssertNil(ScreenTracker.swiftUIName(of: screen))
        XCTAssertEqual(ScreenTracker.stackOwnerName(of: screen), "AccountsView")
        XCTAssertFalse(ScreenTracker.isScreen(owner), "it holds a stack, not a screen")
        XCTAssertTrue(ScreenTracker.lineage(of: screen).contains { $0 === owner })

        let pushed = UIHostingController(rootView: AnyView(Text("next")))
        stack.pushViewController(pushed, animated: false)
        XCTAssertNil(ScreenTracker.stackOwnerName(of: pushed), "only the first screen takes the owner's name")
    }

    @MainActor
    func testControllerAddedToTheWindowByHandIsNotAScreen() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let root = UIViewController()
        window.rootViewController = root
        window.isHidden = false
        defer { window.isHidden = true }
        let floating = UIViewController()
        window.addSubview(floating.view)
        XCTAssertFalse(ScreenTracker.isScreen(floating))
        XCTAssertTrue(ScreenTracker.isScreen(root))

        let sheet = UIViewController()
        root.present(sheet, animated: false)
        XCTAssertTrue(ScreenTracker.isScreen(sheet))
        root.dismiss(animated: false)
    }

    @MainActor
    func testHostingControllerIsNamedAfterItsView() {
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: PaymentView())), "PaymentView")
        XCTAssertEqual(ScreenTracker.swiftUIName(of: UIHostingController(rootView: PaymentView().padding())), "PaymentView")
    }

    @MainActor
    func testViewHiddenInAnyViewIsFound() {
        // SwiftUI shows sheets and pushed pages in hosting controllers of AnyView.
        let host = UIHostingController(rootView: AnyView(PaymentView().padding()))
        XCTAssertEqual(ScreenTracker.swiftUIName(of: host), "PaymentView")
        XCTAssertNil(ScreenTracker.swiftUIName(of: UIHostingController(rootView: AnyView(Text("Hi")))))
    }

    @MainActor
    func testSwiftUICoverAroundApplesControllerIsNamedAfterIt() {
        // `.quickLookPreview` presents a hosting controller whose only child is the preview.
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }

        let cover = UIHostingController(rootView: EmptyView())
        let preview = QLPreviewController()
        cover.addChild(preview)
        preview.didMove(toParent: cover)
        base.present(cover, animated: false)
        XCTAssertTrue(ScreenTracker.appleContent(of: cover) === preview)
        base.dismiss(animated: false)

        // Presented straight from UIKit, the preview is a screen even with its own stack inside.
        let direct = QLPreviewController()
        let inner = UINavigationController(rootViewController: UIViewController())
        direct.addChild(inner)
        inner.didMove(toParent: direct)
        base.present(direct, animated: false)
        XCTAssertTrue(ScreenTracker.isScreen(direct))
        XCTAssertFalse(ScreenTracker.isScreen(inner.viewControllers[0]))
        base.dismiss(animated: false)

        // An app's own helper child doesn't name a SwiftUI screen.
        let screen = UIHostingController(rootView: EmptyView())
        screen.addChild(CardViewController())
        base.present(screen, animated: false)
        XCTAssertNil(ScreenTracker.appleContent(of: screen))
        base.dismiss(animated: false)
    }

    @MainActor
    func testPresentedWrapperIsNamedAfterItsOnlyChild() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let base = UIViewController()
        window.rootViewController = base
        window.isHidden = false
        defer { window.isHidden = true }

        let wrapper = SheetWrapper()
        let card = CardViewController()
        wrapper.addChild(card)
        wrapper.view.addSubview(card.view)
        card.didMove(toParent: wrapper)
        XCTAssertNil(ScreenTracker.wrappedContent(of: wrapper), "not presented yet")

        base.present(wrapper, animated: false)
        XCTAssertTrue(ScreenTracker.wrappedContent(of: wrapper) === card)

        // A wrapper holding more than one child is a screen of its own.
        wrapper.addChild(UIViewController())
        XCTAssertNil(ScreenTracker.wrappedContent(of: wrapper))
        base.dismiss(animated: false)
    }

    @MainActor
    func testDisappearBeforeAnyAppearIsIgnored() {
        let tracker = ScreenTracker()
        tracker.logsToConsole = false
        let splash = CardViewController()
        tracker.didDisappear(splash)
        XCTAssertTrue(tracker.events.isEmpty)
        tracker.didAppear(splash)
        XCTAssertEqual(tracker.events.map(\.kind), [.root], "its first appear is still the app's first screen")
    }
}
