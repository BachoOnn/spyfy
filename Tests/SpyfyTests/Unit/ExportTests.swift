//
//  ExportTests.swift
//  SpyfyTests
//
//  Created by BOniani on 22/12/2026.
//

import SwiftUI
import XCTest
@testable import Spyfy

final class ExportTests: XCTestCase {
    private let graph = ScreenGraph(events: [
        ScreenEvent(screen: "HomeView", kind: .root),
        ScreenEvent(screen: "ArticleView", kind: .push),
        ScreenEvent(screen: "ShareView", kind: .sheet),
        ScreenEvent(screen: "ShareView", kind: .dismiss),
        ScreenEvent(screen: "Inbox<Message>", kind: .tab),
        ScreenEvent(screen: "CameraView", kind: .fullScreen),
    ])

    func testMermaidHasEveryTabArrowAndLeak() {
        XCTAssertEqual(graph.mermaid(titles: ["HomeView": "Home"], leaks: ["CameraView"]), """
        flowchart TD
            subgraph t0["Home"]
            s0["HomeView"]
            s1["ArticleView"]
            s2["ShareView"]
            end
            s3["Inbox#lt;Message#gt;"]
            s4["CameraView"]
            s0 -->|pushed| s1
            s1 -.->|sheet| s2
            s3 ==>|full screen| s4
            classDef leak fill:#ffe3e3,stroke:#e03131,color:#c92a2a
            class s4 leak

        """)
    }

    func testMermaidWithoutLeaksHasNoRed() {
        XCTAssertFalse(graph.mermaid().contains("classDef"))
    }

    @MainActor
    func testPictureShowsEveryTab() throws {
        func height(_ sections: [String]) throws -> CGFloat {
            let parts = sections.map { MapPicture.Part(section: $0, title: "Tab", color: .blue) }
            let data = try XCTUnwrap(MapPicture(graph: graph, parts: parts, leaks: ["CameraView"]).png())
            return try XCTUnwrap(UIImage(data: data)).size.height
        }
        XCTAssertGreaterThan(try height(graph.sections), try height(["HomeView"]))
    }
}
