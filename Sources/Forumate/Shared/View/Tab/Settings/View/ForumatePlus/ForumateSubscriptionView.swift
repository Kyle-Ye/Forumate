//
//  ForumateSubscriptionView.swift
//  Forumate
//
//  Created by Kyle on 2023/9/7.
//

import Foundation
import OpenSwiftUI
import StoreKit

struct ForumateSubscriptionView: View {
    @Environment(PlusManager.self) private var plusManager
    @Environment(\.dismiss) private var dismiss
    @State private var products: [Product] = []
    @State private var loading = true
    @State private var purchasingID: String?
    @State private var statusMessage: String?

    private static let subscriptionProductIDs = [
        "subscription.pro_version.monthly",
        "subscription.pro_version.yearly",
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Image("graph")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 180)
                        .padding()
                    Text("Forumate+")
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("Support independent development of Forumate")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color("graph1"), Color("graph2")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if loading {
                    ProgressView()
                        .padding()
                } else if products.isEmpty {
                    Text("Subscriptions are currently unavailable in this environment.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    VStack(spacing: 12) {
                        ForEach(products, id: \.id) { product in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: product.displayName)
                                        .font(.headline)
                                    Text(verbatim: product.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if purchasingID == product.id {
                                    ProgressView()
                                } else {
                                    Button(product.displayPrice) {
                                        purchase(product)
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                            }
                            .padding()
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }

                if let statusMessage {
                    Text(verbatim: statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button("Restore Purchases") {
                    Task {
                        do {
                            try await AppStore.sync()
                            statusMessage = "Purchases restored."
                        } catch {
                            statusMessage = error.localizedDescription
                        }
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding(16)
        }
        .navigationTitle("Forumate+ Subscription")
        .task {
            loading = true
            defer { loading = false }
            if let loaded = try? await Product.products(for: Self.subscriptionProductIDs) {
                products = loaded.sorted { $0.price < $1.price }
            }
        }
    }

    private func purchase(_ product: Product) {
        Task {
            purchasingID = product.id
            statusMessage = nil
            defer { purchasingID = nil }
            do {
                let result = try await product.purchase()
                if case let .success(verification) = result {
                    try await plusManager.process(verification)
                    dismiss()
                }
            } catch {
                statusMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    ForumateSubscriptionView()
        .environment(PlusManager())
}
