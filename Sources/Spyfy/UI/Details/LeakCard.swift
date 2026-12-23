//
//  LeakCard.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct LeakCard: View {
    let name: String
    let copies: Int

    var body: some View {
        DetailSection("DIDN'T CLOSE") {
            VStack(alignment: .leading, spacing: 14) {
                Text(ScreenGraph.leakExplanation(of: name, copies: copies))
                    .font(.system(size: 15.5)).lineSpacing(4)
                Text("What to check").font(.system(size: 14, weight: .bold))
                ForEach(ScreenGraph.leakChecks, id: \.title) { check in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(check.title).font(.system(size: 14, weight: .semibold))
                        Text(check.text).font(.system(size: 14)).foregroundStyle(Color(.textBody))
                    }
                }
                Text("To see exactly what holds it, open Debug Memory Graph in Xcode's debug bar and search for the screen's name.")
                    .font(.system(size: 13)).foregroundStyle(Color(.textSecondary))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(.leak).opacity(0.1)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color(.leak).opacity(0.5), lineWidth: 1))
        }
    }
}
