//
//  TabCell.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct TabCell: View {
    let title: String
    let image: UIImage?
    let color: Color
    let isPicked: Bool
    let isVisited: Bool
    let isLeaking: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                icon
                Text(title).font(.system(size: 10.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(isPicked ? color : Color(isVisited ? .iconVisited : .iconDisabled))
            .background(RoundedRectangle(cornerRadius: 18).fill(isPicked ? color.opacity(0.15) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isLeaking ? "\(title), has a screen that didn't close" : title)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private var icon: some View {
        (image.map(Image.init(uiImage:)) ?? Image(systemName: "square.grid.2x2"))
            .renderingMode(.template).resizable().scaledToFit()
            .frame(width: 22, height: 22)
            .overlay(alignment: .topTrailing) {
                if isLeaking {
                    Circle().fill(Color(.leak)).frame(width: 9, height: 9).offset(x: 5, y: -3)
                }
            }
    }
}
