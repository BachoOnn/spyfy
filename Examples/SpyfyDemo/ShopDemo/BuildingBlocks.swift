//
//  BuildingBlocks.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

struct Row {
    var title: String
    var detail: String?
    var symbol: String
    var color: UIColor
    var action: (() -> Void)?

    init(title: String, detail: String? = nil, symbol: String, color: UIColor, action: (() -> Void)? = nil) {
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    init(_ product: Product, action: (() -> Void)? = nil) {
        self.init(title: product.name, detail: product.price, symbol: product.symbol, color: product.color, action: action)
    }
}

/// A screen with a list of rows.
class ListVC: UITableViewController {
    var rows: [Row] = [] {
        didSet { if isViewLoaded { tableView.reloadData() } }
    }

    init() {
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.backButtonDisplayMode = .minimal
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = rows[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = UIListContentConfiguration.valueCell()
        content.text = row.title
        content.secondaryText = row.detail
        content.image = UIImage(systemName: row.symbol)
        content.imageProperties.tintColor = row.color
        content.directionalLayoutMargins.top = 18
        content.directionalLayoutMargins.bottom = 18
        cell.contentConfiguration = content
        cell.accessoryType = row.action == nil ? .none : .disclosureIndicator
        cell.selectionStyle = row.action == nil ? .none : .default
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        rows[indexPath.row].action?()
    }
}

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
