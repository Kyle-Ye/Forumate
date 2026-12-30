//
//  ThemeSection.swift
//  Forumate
//
//  Created by Kyle on 2023/9/3.
//

#if os(iOS) || os(macOS)
import SwiftUI

struct ThemeSection: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(PlusManager.self) private var plusManager
    @State private var presentSubscription = false

    var body: some View {
        @Bindable var themeManager = themeManager
        Form {
            Section("Appearance") {
                Picker("Appearance", selection: $themeManager.appearanceState) {
                    Text("Follow System").tag(ThemeManager.AppearanceState.automatic)
                    Text("Light").tag(ThemeManager.AppearanceState.light)
                    Text("Dark").tag(ThemeManager.AppearanceState.dark)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            Section("Custom Theme Colors") {
                if plusManager.plusEntitlement {
                    Toggle(isOn: $themeManager.enableCustomColor) {
                        VStack(alignment: .leading) {
                            Label("Use Custom Theme Colors", systemImage: "crown.fill")
                            Text("Turning this off resets your colors for both Light and Dark modes.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Button("Unlock with Forumate+", systemImage: "lock.fill") {
                        presentSubscription = true
                    }
                    .onChange(of: plusManager.isLoadingEntitlements, initial: true) { _, isLoading in
                        if !isLoading {
                            themeManager.enableCustomColor = false
                        }
                    }
                }
                Group {
                    ColorPicker("Light", selection: $themeManager.lightColor)
                    ColorPicker("Dark", selection: $themeManager.darkColor)
                }
                .disabled(!themeManager.enableCustomColor)
            }
        }
        .formStyle(.grouped)
        .sheet(isPresented: $presentSubscription) {
            ForumatePlusSectionSheet()
        }
    }
}

#Preview {
    ThemeSection()
        .environment(ThemeManager())
        .environment(PlusManager())
}
#endif
