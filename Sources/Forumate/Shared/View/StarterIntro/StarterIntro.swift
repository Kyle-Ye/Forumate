//
//  StarterIntro.swift
//  Forumate
//
//  Created by Kyle on 2023/5/21.
//

import OpenSwiftUI

struct StarterIntro: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    #if os(iOS) || os(visionOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif

    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text("Welcome to Forumate")
                        .font(.system(.title, design: .serif, weight: .bold))
                        .padding()
                        .background(.tint.opacity(0.3), in: RoundedRectangle(cornerRadius: 20))
                    #if os(iOS) || os(visionOS)
                        .padding(.top, verticalSizeClass == .regular ? 60 : 12)
                    #endif
                    Text("Highlighted Features")
                        .font(.system(.title, design: .serif, weight: .bold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                    StarterIntroCardView(card: StarterIntroCard(image: "lasso.and.sparkles", text: "Native Client with Multiple OS Support", style: .pink.opacity(0.3)))
                    if supportsMultipleWindows {
                        StarterIntroCardView(card: StarterIntroCard(image: "macwindow.badge.plus", text: "Multiple Window Support", style: .blue.opacity(0.3)))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button {
                dismiss()
            } label: {
                Text("Continue")
                    .font(.system(.body, design: .rounded, weight: .bold))
                #if !os(watchOS)
                    .padding(.vertical, 5)
                #endif
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            #if !os(watchOS)
                .padding(.horizontal, 50)
                .padding(.vertical)
            #endif
        }
    }
}

#Preview("Intro") {
    StarterIntro()
}
