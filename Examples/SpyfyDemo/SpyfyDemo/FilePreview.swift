//
//  FilePreview.swift
//  SpyfyDemo
//
//  Created by BOniani on 21/12/2026.
//

import QuickLook

/// A small text file for Apple's file preview. QuickLook builds its own controllers inside
/// the preview, and the map should still show it as one screen.
enum Receipt {
    static let url: URL = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Receipt.txt")
        try? "Receipt\n\nCoffee  4.50\nTotal   4.50".write(to: url, atomically: true, encoding: .utf8)
        return url
    }()

    /// QuickLook's preview controller showing the receipt, for UIKit.
    static func previewController() -> QLPreviewController {
        let preview = QLPreviewController()
        preview.dataSource = source
        return preview
    }

    private static let source = Source()

    private final class Source: NSObject, QLPreviewControllerDataSource {
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            Receipt.url as NSURL
        }
    }
}
