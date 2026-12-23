//
//  NewCommunity.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

import SwiftData
import SwiftUI

struct NewCommunity: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var urlInput = ""
    @State private var loading = false
    @State private var loadingError = false

    private var url: URL? { CommunityManager.communityURL(from: urlInput) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        "Community URL",
                        text: $urlInput,
                        prompt: Text("Example: forums.example.com")
                    )
                    .autocorrectionDisabled()
                    .textContentType(.URL)
                    #if !os(macOS)
                        .textInputAutocapitalization(.never)
                    #endif
                    #if !os(macOS) && !os(watchOS)
                        .keyboardType(.URL)
                    #endif
                } footer: {
                    Text("Forumate only supports communities built using the Discourse platform and running HTTPS. Please consult the support page for help regarding supported communities.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Community")
            #if os(iOS) || os(visionOS) || os(watchOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
                .submitLabel(.go)
                .onSubmit(addCommunity)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() }
                        #if os(tvOS)
                            .labelStyle(.iconOnly)
                        #endif
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        if loading {
                            ProgressView()
                        } else {
                            Button("Add", systemImage: "checkmark", action: addCommunity)
                                .disabled(url == nil)
                            #if os(tvOS)
                                .labelStyle(.iconOnly)
                            #endif
                        }
                    }
                }
                .alert("Could not add community", isPresented: $loadingError) {} message: {
                    Text("The community provided does not like a Discourse community.")
                }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }

    private func addCommunity() {
        guard let url, !loading else { return }
        loading = true
        Task {
            do {
                try await context.addCommunity(at: url)
                dismiss()
            } catch {
                loadingError = true
            }
            loading = false
        }
    }
}

extension ModelContext {
    /// Adds the community at `url` after the existing ones, unless it was already added.
    @MainActor
    func addCommunity(at url: URL) async throws {
        let existing = try fetch(FetchDescriptor<Community>())
        guard !existing.contains(where: { $0.host == url }) else { return }
        let community = try await CommunityManager.shared.createCommunity(url)
        community.sortIndex = (existing.map(\.sortIndex).max() ?? -1) + 1
        insert(community)
    }
}

#Preview {
    NewCommunity()
        .modelContainer(previewContainer)
}
