//
//  CheckoutCoordinator.swift
//  ShopDemo
//
//  Created by BOniani on 22/12/2026.
//

import UIKit

/// Address, then payment, inside a sheet with its own navigation stack.
@MainActor
final class CheckoutCoordinator {
    let navigation = UINavigationController()
    var onFinish: (() -> Void)?

    func start() {
        let address = AddressVC()
        address.onContinue = { [weak self] in self?.showPayment() }
        navigation.viewControllers = [address]
    }

    private func showPayment() {
        let payment = PaymentVC()
        payment.onPay = { [weak self] in self?.onFinish?() }
        navigation.pushViewController(payment, animated: true)
    }
}
