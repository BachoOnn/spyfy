//
//  Note.swift
//  Spyfy
//
//  Created by BOniani on 23/12/2026.
//

import SwiftUI

struct Note: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(Color(.textSecondary))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
            .padding(.top, 60)
            .frame(maxWidth: .infinity)
    }
}
