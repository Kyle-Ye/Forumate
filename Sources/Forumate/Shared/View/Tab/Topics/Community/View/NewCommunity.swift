//
//  NewCommunity.swift
//  Forumate
//
//  Created by Kyle on 2023/5/20.
//

#if os(iOS)
import Accessibility
import Observation
#endif
import SwiftData
import SwiftUI

struct NewCommunity: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var urlInput = ""
    private var url: URL? { CommunityManager.communityURL(from: urlInput) }

    #if os(iOS)
    let onOpen: (Community) -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Query private var communities: [Community]
    @State private var addition = CommunityAddition()
    @FocusState private var inputFocused: Bool

    private var savedCommunity: Community? {
        url.flatMap { CommunityManager.savedCommunity(at: $0, in: communities) }
    }

    private var canSubmit: Bool {
        url != nil && (!addition.isAdding || savedCommunity != nil)
    }

    var body: some View {
        let saved = savedCommunity
        NavigationStack {
            Form {
                Section {
                    urlField
                        .listRowInsets(EdgeInsets(top: 0, leading: 15, bottom: 0, trailing: 4))
                } header: {
                    CommunitySectionHeader(title: "Community URL", textColor: .communitySheetCaption)
                        .accessibilityHidden(true)
                } footer: {
                    feedback(for: saved)
                        .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 12)
                }
            }
            .formStyle(.grouped)
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .navigationTitle("Add Community")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        addition.cancel()
                        dismiss()
                    } label: {
                        Text("Cancel")
                            .foregroundStyle(.tint)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: submit) {
                        (saved == nil ? Text("Add") : Text("Open"))
                            .font(.headline)
                            .frame(minWidth: 36, minHeight: 44)
                            .contentShape(.rect)
                            .foregroundStyle(colorScheme == .dark ? Color(rgb: 0x100A0E) : Color.white)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .disabled(!canSubmit)
                    .accessibilityLabel { _ in
                        if let saved {
                            Text("Open \(saved.title)")
                        } else if let domain = url?.host(percentEncoded: false) {
                            Text("Add \(domain)")
                        } else {
                            Text("Add Community")
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onChange(of: saved?.id) { _, id in
            if id != nil { addition.cancel() }
        }
        .onDisappear(perform: addition.cancel)
    }

    private var urlField: some View {
        HStack(spacing: 0) {
            TextField(
                "Community URL",
                text: Binding(get: { urlInput }, set: updateInput),
                prompt: Text("Example: forums.example.com")
            )
            .textContentType(.URL)
            .keyboardType(.URL)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .focused($inputFocused)
            .submitLabel(.go)
            .onSubmit(submit)
            .frame(minHeight: 53)

            if !urlInput.isEmpty {
                Button {
                    updateInput("")
                    inputFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(reduceTransparency ? Color.primary : Color.readingSecondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear URL")
            }
        }
    }

    @ViewBuilder
    private func feedback(for saved: Community?) -> some View {
        if let saved {
            let group = saved.pin ? String(localized: "Pinned Communities") : String(localized: "My Communities")
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(saved.title) already added")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.primary)
                    Text("Saved in \(group).")
                        .font(.footnote)
                        .foregroundStyle(reduceTransparency ? Color.primary : Color.communitySheetCaption)
                }
            }
            .accessibilityElement(children: .combine)
        } else if url == nil, !urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            CommunityErrorLabel(message: String(localized: "Enter a valid HTTPS community URL."))
        } else if let error = addition.errorMessage {
            CommunityErrorLabel(message: error)
        } else if addition.isAdding {
            ProgressView("Add Community")
        } else {
            Text("Forumate only supports communities built using the Discourse platform and running HTTPS. Please consult the support page for help regarding supported communities.")
        }
    }

    private func updateInput(_ text: String) {
        guard text != urlInput else { return }
        addition.cancel()
        urlInput = text
    }

    private func submit() {
        guard canSubmit, let url else { return }
        if let saved = savedCommunity {
            addition.cancel()
            onOpen(saved)
            dismiss()
        } else {
            addition.add(url, to: context) { dismiss() }
        }
    }
    #else
    @State private var loading = false
    @State private var loadingError = false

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
            #if os(visionOS) || os(watchOS)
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
    #endif
}

#if os(iOS)
/// Each add control owns a single cancellable validation, not a shared draft.
@MainActor
@Observable
final class CommunityAddition {
    private var task: Task<Void, Never>?
    private(set) var errorMessage: String?
    var isAdding: Bool { task != nil }

    func add(_ url: URL, to context: ModelContext, onSuccess: @escaping () -> Void = {}) {
        guard !isAdding else { return }
        errorMessage = nil
        task = Task {
            do {
                try await context.addCommunity(at: url)
                guard !Task.isCancelled else { return }
                task = nil
                onSuccess()
            } catch {
                guard !Task.isCancelled else { return }
                task = nil
                errorMessage = (error as? URLError)?.localizedDescription
                    ?? String(localized: "Could not verify this Discourse community. Check the URL and try again.")
            }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        errorMessage = nil
    }
}

struct CommunityErrorLabel: View {
    let message: String
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Label {
            Text(message)
        } icon: {
            Image(systemName: "exclamationmark.circle.fill").accessibilityHidden(true)
        }
        .foregroundStyle(reduceTransparency ? Color.primary : Color.readingError)
        .font(.footnote)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: message, initial: true) { _, message in
            AccessibilityNotification.Announcement(message).post()
        }
    }
}
#endif

extension ModelContext {
    /// Returns the saved community or validates and appends a new one.
    @MainActor
    @discardableResult
    func addCommunity(
        at url: URL,
        creator: @MainActor (URL) async throws -> Community = { try await CommunityManager.shared.createCommunity($0) }
    ) async throws -> Community {
        let request = FetchDescriptor<Community>()
        #if os(iOS)
        try Task.checkCancellation()
        guard let root = CommunityManager.communityURL(from: url.absoluteString) else { throw URLError(.badURL) }
        if let saved = CommunityManager.savedCommunity(at: root, in: try fetch(request)) { return saved }

        let community = try await creator(root)
        try Task.checkCancellation()
        // Another window or recommendation may have finished while validation was suspended.
        let current = try fetch(request)
        if let saved = CommunityManager.savedCommunity(at: root, in: current) { return saved }
        community.sortIndex = Community.nextSortIndex(in: current, pinned: false)
        insert(community)
        do {
            try save()
        } catch {
            delete(community)
            throw error
        }
        #else
        let existing = try fetch(request)
        if let saved = existing.first(where: { $0.host == url }) { return saved }
        let community = try await creator(url)
        community.sortIndex = (existing.map(\.sortIndex).max() ?? -1) + 1
        insert(community)
        #endif
        return community
    }
}

#Preview {
    #if os(iOS)
    NewCommunity(onOpen: { _ in })
        .modelContainer(previewContainer)
    #else
    NewCommunity()
        .modelContainer(previewContainer)
    #endif
}
