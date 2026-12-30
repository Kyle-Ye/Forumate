//
//  PrivacyPolicySection.swift
//  Forumate
//
//  Created by Kyle on 2023/6/6.
//

import SwiftUI

struct PrivacyPolicySection: View {
    var body: some View {
        ScrollView {
            Text("We do not collect any information about you or your device.")
                .textCase(.uppercase)
                .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                .padding()
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

#Preview {
    PrivacyPolicySection()
}
