//
//  SettingsTabRoot.swift
//  Forumate
//
//  Created by Kyle on 2023/5/21.
//

import SwiftUI

struct SettingsTabRoot: View {
    @Binding var selection: SettingsTabDestination?
    @State private var showStarterIntro = false

    var body: some View {
        List(selection: $selection) {
            Section {
                row(.forumatePlus) {
                    SettingIcon(icon: "star.circle.fill", style: .yellow)
                }
                #if os(iOS) || os(tvOS)
                row(.iconSelector) {
                    Image(IconSelectorSection.Icon.current.iconName)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 25)
                        .clipShape(.rect(cornerRadius: 5))
                }
                #endif
                #if os(iOS)
                row(.theme) {
                    SettingIcon(icon: "globe", style: .blue)
                }
                #endif
            }
            Section {
                row(.general) {
                    SettingIcon(icon: "gear", style: .gray)
                }
                #if DEBUG
                row(.notification) {
                    SettingIcon(icon: "bell.badge.fill", style: .red)
                }
                #endif
            }
            Section {
                row(.support) {
                    SettingIcon(icon: "megaphone.fill", style: .blue)
                }
                row(.privacy) {
                    SettingIcon(icon: "lock.fill", style: .purple)
                }
                row(.acknowledgement) {
                    SettingIcon(icon: "heart.fill", style: .pink)
                }
            } footer: {
                Text(verbatim: """
                \(AppInfo.name) v\(AppInfo.version) Build \(AppInfo.buildNumber)
                \(AppInfo.OSVersion)
                """)
                .multilineTextAlignment(.leading)
                #if os(iOS) || os(visionOS)
                    .textSelection(.enabled)
                #endif
            }
        }
        #if os(iOS) || os(visionOS)
        .listStyle(.insetGrouped)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Starter Intro", systemImage: "info") {
                    showStarterIntro = true
                }
            }
        }
        .sheet(isPresented: $showStarterIntro) {
            StarterIntro()
        }
        .navigationTitle("Settings")
    }

    @ViewBuilder
    private func row(_ destination: SettingsTabDestination, @ViewBuilder icon: () -> some View) -> some View {
        let label = Label { Text(destination.title) } icon: { icon() }
        #if os(tvOS)
        Button { selection = destination } label: { label }
        #else
        NavigationLink(value: destination) { label }
        #endif
    }
}

#Preview {
    NavigationStack {
        SettingsTabRoot(selection: .constant(nil))
    }
}
