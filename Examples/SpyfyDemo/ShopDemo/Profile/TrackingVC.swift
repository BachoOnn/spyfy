//
//  TrackingVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// Leaks on purpose: the repeating timer holds the screen, and nobody stops the timer. Go back
/// and Spyfy marks it red. To fix it, write `[weak self]` in the closure and call
/// `timer?.invalidate()` in `viewDidDisappear`.
final class TrackingVC: StackVC {
    private var timer: Timer?
    private var minutes = 12
    private lazy var status = label("Arrives in 12 minutes", style: .title2)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Track my order"
        add(status)
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            self.minutes = max(1, self.minutes - 1)
            self.status.text = "Arrives in \(self.minutes) minutes"
        }
    }
}
