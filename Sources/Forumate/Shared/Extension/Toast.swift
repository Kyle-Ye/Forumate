//
//  Toast.swift
//  Forumate
//
//  Created by Kyle on 2023/9/1.
//

import Foundation
import OpenSwiftUI

private struct OSToastModifier<ToastContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let label: () -> ToastContent

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if isPresented {
                    label()
                        .labelStyle(ToastLabelStyle())
                        .padding(.top, 12)
                        .shadow(radius: 8)
                        .onTapGesture {
                            isPresented = false
                        }
                        .task {
                            try? await Task.sleep(for: .seconds(2))
                            isPresented = false
                        }
                }
            }
    }
}

extension View {
    func toast(isPresented: Binding<Bool>, label: @escaping () -> some View) -> some View {
        modifier(OSToastModifier(isPresented: isPresented, label: label))
    }
}

struct ToastLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
            configuration.title
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.tint)
        .background(.thinMaterial)
        .clipShape(Capsule())
    }
}
