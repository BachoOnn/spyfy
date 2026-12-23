//
//  StackVC.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// A screen with views stacked from top to bottom.
class StackVC: UIViewController {
    private let stack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.backButtonDisplayMode = .minimal
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])
    }

    func add(_ view: UIView) {
        stack.addArrangedSubview(view)
    }

    func label(_ text: String, style: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }

    func button(_ title: String, filled: Bool = false, action: @escaping () -> Void) -> UIButton {
        var configuration: UIButton.Configuration = filled ? .filled() : .gray()
        configuration.buttonSize = .large
        return UIButton(configuration: configuration, primaryAction: UIAction(title: title) { _ in action() })
    }

    func picture(of product: Product, height: CGFloat) -> UIView {
        let picture = UIImageView(image: UIImage(systemName: product.symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 90)))
        picture.tintColor = product.color
        picture.contentMode = .center
        picture.backgroundColor = product.color.withAlphaComponent(0.15)
        picture.layer.cornerRadius = 24
        picture.heightAnchor.constraint(equalToConstant: height).isActive = true
        return picture
    }
}
