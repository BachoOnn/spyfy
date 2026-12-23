//
//  UIViewController+Spyfy.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import UIKit

extension UIViewController {
    enum ScreenState { case shown, covered }

    private static var nameKey: UInt8 = 0
    private static var stateKey: UInt8 = 0

    /// Stored on the controller, so a screen keeps its name when it leaves.
    var screenName: String? {
        get { objc_getAssociatedObject(self, &Self.nameKey) as? String }
        set { objc_setAssociatedObject(self, &Self.nameKey, newValue, .OBJC_ASSOCIATION_COPY_NONATOMIC) }
    }

    /// `nil` before the screen first appears and after it leaves.
    var screenState: ScreenState? {
        get { objc_getAssociatedObject(self, &Self.stateKey) as? ScreenState }
        set { objc_setAssociatedObject(self, &Self.stateKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    /// The controller and the containers it sits in, from the inside out.
    var lineage: [UIViewController] {
        Array(sequence(first: self, next: \.parent))
    }

    var outermostContainer: UIViewController {
        lineage.last ?? self
    }
}
