//
//  ViewByMenuButton.swift
//  Forumate
//
//  Created by Kyle on 2023/5/21.
//

import OpenSwiftUI

struct ViewByMenuButton: View {
    @EnvironmentObject private var state: CommunityDetailState

    var body: some View {
        #if os(iOS) || os(visionOS) || os(macOS) || os(tvOS)
        Menu {
            ForEach(CommunityDetailState.ViewByType.allCases, id: \.rawValue) { type in
                Button {
                    state.viewByType = type
                } label: {
                    if state.viewByType == type {
                        Text(verbatim: "✓ \(type.rawValue.capitalized)")
                    } else {
                        Text(verbatim: type.rawValue.capitalized)
                    }
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .font(.system(size: 20))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
        }
        #else
        EmptyView()
        #endif
    }
}

#Preview {
    ViewByMenuButton()
        .buttonStyle(.borderedProminent)
        .environmentObject(CommunityDetailState(community: .swift))
}
