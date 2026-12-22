//
//  Screens.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

struct Product {
    let name: String
    let price: String
    let symbol: String
    let color: UIColor

    static let all = [
        Product(name: "Trail Shoes", price: "$89", symbol: "shoe.fill", color: .systemOrange),
        Product(name: "Rain Jacket", price: "$120", symbol: "cloud.rain.fill", color: .systemBlue),
        Product(name: "Backpack", price: "$65", symbol: "backpack.fill", color: .systemGreen),
        Product(name: "Headlamp", price: "$32", symbol: "flashlight.on.fill", color: .systemPurple),
    ]
}

// MARK: - Shop tab

final class ShopVC: ListVC {
    var onSelect: ((Product) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Shop"
        rows = Product.all.map { product in
            Row(product) { [weak self] in self?.onSelect?(product) }
        }
    }
}

final class ProductVC: StackVC {
    var onReviews: (() -> Void)?
    var onSizeGuide: (() -> Void)?
    var onPhoto: (() -> Void)?
    var onAddToBag: (() -> Void)?
    private let product: Product

    init(product: Product) {
        self.product = product
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = product.name
        add(picture(of: product, height: 220))
        add(label(product.price, style: .title1))
        add(button("Add to bag", filled: true) { [weak self] in self?.onAddToBag?() })
        add(button("See photo") { [weak self] in self?.onPhoto?() })
        add(button("Size guide") { [weak self] in self?.onSizeGuide?() })
        add(button("Reviews") { [weak self] in self?.onReviews?() })
    }
}

final class ReviewsVC: ListVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Reviews"
        rows = [
            Row(title: "Great on wet rocks", detail: "★★★★★", symbol: "text.bubble.fill", color: .systemYellow),
            Row(title: "Fits a bit small", detail: "★★★★", symbol: "text.bubble.fill", color: .systemYellow),
        ]
    }
}

final class SizeGuideVC: StackVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        add(label("Size guide", style: .title2))
        add(label("Between two sizes? Take the bigger one.", style: .body))
    }
}

final class PhotoVC: StackVC {
    var onClose: (() -> Void)?
    private let product: Product

    init(product: Product) {
        self.product = product
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        add(picture(of: product, height: 480))
        add(button("Close") { [weak self] in self?.onClose?() })
    }
}

// MARK: - Bag tab

final class BagVC: ListVC {
    var onCheckout: (() -> Void)?
    var products: [Product] = [] {
        didSet { showProducts() }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bag"
        showProducts()
    }

    private func showProducts() {
        rows = products.map { Row($0) } + [
            products.isEmpty
                ? Row(title: "Your bag is empty", symbol: "bag", color: .systemGray)
                : Row(title: "Check out", symbol: "creditcard.fill", color: .systemIndigo) { [weak self] in self?.onCheckout?() },
        ]
    }
}

final class AddressVC: StackVC {
    var onContinue: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Address"
        add(label("1 Mountain Road", style: .title2))
        add(button("Continue", filled: true) { [weak self] in self?.onContinue?() })
    }
}

final class PaymentVC: StackVC {
    var onPay: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Payment"
        add(label("Pay when it arrives", style: .title2))
        add(button("Place order", filled: true) { [weak self] in self?.onPay?() })
    }
}

// MARK: - Profile tab

final class ProfileVC: ListVC {
    var onTrackOrder: (() -> Void)?
    var onSettings: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Profile"
        rows = [
            Row(title: "Track my order", symbol: "shippingbox.fill", color: .systemBrown) { [weak self] in self?.onTrackOrder?() },
            Row(title: "Settings", symbol: "gearshape.fill", color: .systemGray) { [weak self] in self?.onSettings?() },
        ]
    }
}

final class SettingsVC: ListVC {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        rows = [Row(title: "Notifications", detail: "On", symbol: "bell.fill", color: .systemRed)]
    }
}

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
