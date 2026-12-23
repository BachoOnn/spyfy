//
//  KindChip.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct KindChip: View {
    let mark: String
    let foreground: Color
    let background: Color

    var body: some View {
        Text(mark)
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(foreground)
            .frame(width: 30, height: 30)
            .background(RoundedRectangle(cornerRadius: 10).fill(background))
    }
}

extension KindChip {
    init(kind: ScreenEvent.Kind, tabColor: Color) {
        let isRoot = kind == .root
        self.init(mark: kind.mark, foreground: isRoot ? tabColor : kind.color,
                  background: isRoot ? tabColor.opacity(0.2) : kind.chipColor)
    }
}
