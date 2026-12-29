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
    #if os(iOS)
    @Environment(ThemeManager.self) private var themeManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var secondary: Color { reduceTransparency ? .primary : .readingSecondary }

    private var appearanceTitle: LocalizedStringKey {
        switch themeManager.appearanceState {
        case .automatic: "Follow System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
    #endif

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
                        #if os(iOS)
                        .frame(width: 28, height: 28)
                        .clipShape(.rect(cornerRadius: 7))
                        #else
                        .frame(height: 25)
                        .clipShape(.rect(cornerRadius: 5))
                        #endif
                }
                #endif
                #if os(iOS)
                row(.theme, value: appearanceTitle) {
                    SettingIcon(icon: "circle.lefthalf.filled", style: .blue)
                }
                #endif
            }
            Section {
                row(.general) {
                    #if os(iOS)
                    SettingIcon(icon: "gearshape", style: .gray)
                    #else
                    SettingIcon(icon: "gear", style: .gray)
                    #endif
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
                #if os(iOS)
                    .font(.footnote)
                    .foregroundStyle(secondary)
                #endif
                #if os(iOS) || os(visionOS)
                    .textSelection(.enabled)
                #endif
            }
        }
        #if os(iOS) || os(visionOS)
        .listStyle(.insetGrouped)
        #endif
        #if os(iOS)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .listSectionSpacing(22)
        .environment(\.defaultMinListRowHeight, 54)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Starter Intro", systemImage: "info") {
                    showStarterIntro = true
                }
                #if os(iOS)
                .foregroundStyle(.tint)
                #endif
            }
        }
        .sheet(isPresented: $showStarterIntro) {
            StarterIntro()
        }
        .navigationTitle("Settings")
    }

    #if os(iOS)
    private func hasDivider(after destination: SettingsTabDestination) -> Bool {
        switch destination {
        case .forumatePlus, .iconSelector, .support, .privacy: true
        #if DEBUG
        case .general: true
        #endif
        default: false
        }
    }

    @ViewBuilder
    private func row(
        _ destination: SettingsTabDestination,
        value: LocalizedStringKey? = nil,
        @ViewBuilder icon: () -> some View
    ) -> some View {
        let title = Text(destination.title)
        let link = NavigationLink(value: destination) {
            Label {
                if let value {
                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(HStackLayout())
                    layout {
                        title.frame(maxWidth: .infinity, alignment: .leading)
                        Text(value)
                            .font(.subheadline)
                            .foregroundStyle(secondary)
                    }
                } else {
                    title
                }
            } icon: {
                icon().accessibilityHidden(true)
            }
            .font(.body)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
        }
        .groupedReadingRow(divider: hasDivider(after: destination))
        .accessibilityLabel(title)

        if let value {
            link.accessibilityValue(Text(value))
        } else {
            link
        }
    }
    #else
    @ViewBuilder
    private func row(_ destination: SettingsTabDestination, @ViewBuilder icon: () -> some View) -> some View {
        let label = Label { Text(destination.title) } icon: { icon() }
        #if os(tvOS)
        Button { selection = destination } label: { label }
        #else
        NavigationLink(value: destination) { label }
        #endif
    }
    #endif
}

#Preview {
    NavigationStack {
        SettingsTabRoot(selection: .constant(nil))
    }
    #if os(iOS)
    .environment(ThemeManager())
    #endif
}
