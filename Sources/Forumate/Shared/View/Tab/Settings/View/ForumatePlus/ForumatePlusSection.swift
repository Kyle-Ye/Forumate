//
//  ForumatePlusSection.swift
//  Forumate
//
//  Created by Kyle on 2023/6/19.
//

import Foundation
import OpenSwiftUI
import StoreKit

struct ForumatePlusSection: View {
    @Environment(PlusManager.self) private var plusManager
    @Environment(\.dismiss) private var dismiss
    @State private var lifetimeProduct: Product?
    @State private var isPurchasing = false
    @State private var purchaseErrorMessage: String?

    var body: some View {
        Form {
            Section {
                if plusManager.plusEntitlement {
                    Text(verbatim: "✅")
                }
                if plusManager.lifeTimeEntitlement {
                    HStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(.yellow)
                        Text("You have a lifetime Forumate+ membership.")
                    }
                } else {
                    switch plusManager.subscriptionStatus {
                    case .notActive:
                        Text("You do not have any active Forumate+ subscription")
                    case .active:
                        Text("You have an active Forumate+ subscription. Thank you for your support.")
                    case .expired:
                        Text("Your Forumate+ subscription is expired")
                    }
                }
            }
            Section {
                Text("App Icon Replacement") + Text(verbatim: " *")
                Text("Theme Color Customization") + Text(verbatim: " *")
            } header: {
                Text("Exclusive features")
            } footer: {
                Text(verbatim: "* ") + Text("Only avaiable on supported platforms")
            }
            Section {
                Text("Forumate's most feature is free and its source code is avaiable on GitHub.")
                Text("You can support this project by becoming a Forumate+ Member via **Subscription Plan** or **Lifetime Plan**")
            }
            Section {
                NavigationLink {
                    ForumateSubscriptionView()
                } label: {
                    Text("Development Support Subscription")
                }
            } header: {
                Text("Subscription Plan")
            }
            if !plusManager.lifeTimeEntitlement {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 32, height: 32)
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: lifetimeProduct?.displayName ?? "Forumate+ Lifetime")
                                .font(.headline)
                            Text(verbatim: lifetimeProduct?.description ?? "One-time purchase to unlock all Forumate+ features forever.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if isPurchasing {
                            ProgressView()
                        } else {
                            Button(lifetimeProduct?.displayPrice ?? "Buy") {
                                purchaseLifetime()
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(lifetimeProduct == nil)
                        }
                    }
                    if let purchaseErrorMessage {
                        Text(verbatim: purchaseErrorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("Lifetime Plan")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Forumate+")
        .task {
            if let products = try? await Product.products(for: ["nonconsumable.pro_version"]) {
                lifetimeProduct = products.first
            }
        }
    }

    private func purchaseLifetime() {
        guard let product = lifetimeProduct else { return }
        Task {
            isPurchasing = true
            purchaseErrorMessage = nil
            defer { isPurchasing = false }
            do {
                let result = try await product.purchase()
                if case let .success(verification) = result {
                    try await plusManager.process(verification)
                    dismiss()
                }
            } catch {
                purchaseErrorMessage = error.localizedDescription
            }
        }
    }
}

struct ForumatePlusSectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PlusManager.self) private var plusManager

    var body: some View {
        NavigationStack {
            ForumatePlusSection()
                .osToolbar(id: "plus-sheet-close") {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
        }
    }
}

#Preview {
    NavigationStack {
        ForumatePlusSection()
    }
    .environment(PlusManager())
}
