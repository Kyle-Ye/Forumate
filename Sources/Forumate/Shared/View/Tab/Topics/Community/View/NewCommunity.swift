//
//  NewCommunity.swift
//  Forumate
//
//  Created by Kyle on 2023/4/20.
//

import DiscourseKit
import Foundation
import OpenSwiftUI
import os.log

struct NewCommunity: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @Environment(CommunityStore.self) private var communityStore

    @State private var urlInput = ""
    @State private var loading = false
    @State private var loadingError = false

    private static let logger = Logger(subsystem: Logger.subsystem, category: "NewCommunity")

    private var url: URL? {
        let trimmed = urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasPrefix("https://") || trimmed.hasPrefix("http://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://\(trimmed)")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        "Example: forums.example.com",
                        text: $urlInput,
                        prompt: Text("Example: forums.example.com")
                    )
                } header: {
                    Text("Add Community")
                } footer: {
                    Text("Forumate only supports communities built using the Discourse platform and running HTTPS. Please consult the support page for help regarding supported communities.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Community")
            .submitLabel(.send)
            .onSubmit { tryAddCommunity() }
            .osToolbar(
                id: "new-community-\(loading)-\(url == nil)",
                leading: {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.tint)
                        .buttonStyle(.plain)
                },
                trailing: {
                    if loading {
                        ProgressView()
                    } else {
                        Button("Add") { tryAddCommunity() }
                            .font(.body.bold())
                            .foregroundStyle(url == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                            .disabled(url == nil)
                            .buttonStyle(.plain)
                    }
                }
            )
            .alert("Could not add community", isPresented: $loadingError) {
                Button(role: .cancel) {
                    NewCommunity.logger.info("Failed to add community for \(urlInput)")
                } label: {
                    Text("OK")
                }
            } message: {
                Text("The community provided does not like a Discourse community.")
            }
        }
    }

    private func tryAddCommunity() {
        guard let url else { return }
        Task {
            loading = true
            do {
                let community = try await CommunityManager.shared.createCommunity(url)
                communityStore.add(community)
                dismiss()
            } catch {
                loadingError = true
            }
            loading = false
        }
    }
}

struct NewCommunityView_Previews: PreviewProvider {
    static var previews: some View {
        NewCommunity()
            .environmentObject(AppState())
            .environment(CommunityStore.preview)
    }
}
