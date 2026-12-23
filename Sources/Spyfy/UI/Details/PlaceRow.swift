//
//  PlaceRow.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct PlaceRow<Icon: View>: View {
    let depth: Int
    let title: String
    var detail: String?
    var isBold = false
    let chip: Color
    @ViewBuilder let icon: Icon

    var body: some View {
        HStack(spacing: 10) {
            icon
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 9).fill(chip))
            Text(title).font(.system(size: 14, weight: isBold ? .bold : .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            if let detail {
                Text(detail).font(.system(size: 12)).foregroundStyle(Color(.textSecondary)).lineLimit(1)
            }
        }
        .frame(height: 40)
        .padding(.leading, CGFloat(min(depth, 5)) * 18)
    }
}
