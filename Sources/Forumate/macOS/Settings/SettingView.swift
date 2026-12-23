//
//  SettingView.swift
//  ForumateMac
//
//  Created by Kyle on 2023/11/24.
//

import SwiftUI

struct SettingView: View {
    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                GeneralSection()
            }
            Tab("Forumate+", systemImage: "star") {
                NavigationStack {
                    ForumatePlusSection()
                }
            }
            Tab("Theme", systemImage: "globe") {
                ThemeSection()
            }
            Tab("Support", systemImage: "megaphone") {
                SupportSection()
            }
            Tab("Privacy Policy", systemImage: "lock") {
                PrivacyPolicySection()
            }
        }
        .frame(minWidth: 600, minHeight: 400)
    }
}

#Preview {
    SettingView()
        .environment(PlusManager())
        .environment(ThemeManager())
}
