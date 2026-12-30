//
//  SupportSection.swift
//  Forumate
//
//  Created by Kyle on 2023/6/6.
//

import SwiftUI

struct SupportSection: View {
    var body: some View {
        Form {
            Section {
                Link(destination: URL(string: "https://github.com/Kyle-Ye/Forumate/issues/new?template=BUG_REPORT.yml")!) {
                    Label("Report a Problem", image: "github.fill")
                }
                Link(destination: URL(string: "https://github.com/Kyle-Ye/Forumate/issues/new?template=FEATURE_SUGGESTION.yml")!) {
                    Label("Suggest a Feature", image: "github.fill")
                }
                Link(destination: URL(string: "https://meta.discourse.org/t/forumate-native-discourse-client-for-ios")!) {
                    Label("Discuss Forumate on Discourse", image: "discourse.fill")
                }
                Link(destination: URL(string: "https://discord.gg/ZHq5PzbGmE")!) {
                    Label("Join Forumate on Discord", image: "discord.fill")
                }
            } header: {
                Text("Feedback")
            }
            Section {
                Link(destination: URL(string: "https://github.com/Kyle-Ye/Forumate/issues/new?template=RECOMMEND_FORUM.yml")!) {
                    Label("Suggest a Community", image: "git.pullrequest")
                }
                Link(destination: URL(string: "https://github.com/Kyle-Ye/Forumate/issues/new?template=NEW_ICON.yml")!) {
                    Label("Submit an App Icon", image: "git.pullrequest")
                }
            } header: {
                Text("Contribute to Forumate")
            }
            Section {
                Link(destination: URL(string: "https://github.com/Kyle-Ye/Forumate")!) {
                    Label("View Source on GitHub", image: "logo.git.fill")
                }
            } header: {
                Text("Source Code")
            }
            Section {
                Link(destination: URL(string: "https://twitter.com/ForumateApp")!) {
                    Label("Follow @ForumateApp on X", image: "twitter")
                }
            } header: {
                Text("Other")
            }
        }
        .symbolRenderingMode(.multicolor)
        .formStyle(.grouped)
    }
}

#Preview {
    SupportSection()
}
