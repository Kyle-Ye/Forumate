//
//  ForumatePlusSection.swift
//  Forumate
//
//  Created by Kyle on 2023/6/19.
//

import StoreKit
import SwiftUI

struct ForumatePlusSection: View {
    @Environment(PlusManager.self) private var plusManager
    @State private var presentSubscription = false

    var body: some View {
        Form {
            Section {
                if plusManager.isLoadingEntitlements {
                    Text("Checking Forumate+ membership…")
                } else {
                    if plusManager.plusEntitlement {
                        Text(verbatim: "✅")
                    }
                    if plusManager.lifeTimeEntitlement {
                        Label("You have a lifetime Forumate+ membership.", systemImage: "crown.fill")
                    } else {
                        switch plusManager.subscriptionStatus {
                        case .notActive:
                            Text("No active Forumate+ membership found.")
                        case .active:
                            Text("Your Forumate+ subscription is active. Thank you for your support.")
                        case .expired:
                            Text("Your Forumate+ subscription has expired.")
                        }
                    }
                }
            }
            Section {
                Text("\(Text("Alternate App Icons")) *")
                Text("\(Text("Custom Theme Colors")) *")
            } header: {
                Text("Exclusive features")
            } footer: {
                Text("* \(Text("Change the app icon on iPhone, iPad, and Apple TV. Customize theme colors on iPhone, iPad, and Mac."))")
            }
            Section {
                Text("Most Forumate features are free. The source code is on GitHub.")
                Text("Support Forumate with a **subscription** or a **lifetime membership**.")
            }
            Section {
                NavigationLink {
                    ForumateSubscriptionView()
                } label: {
                    Text("View Subscriptions or Restore Purchases")
                }
            } header: {
                Text("Subscriptions")
            }
            if !plusManager.lifeTimeEntitlement {
                Section {
                    ProductView(id: "nonconsumable.pro_version") {
                        Image(systemName: "crown.fill")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(Color.accentColor)
                    }
                } header: {
                    Text("Lifetime Membership")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Forumate+")
    }
}

struct ForumatePlusSectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PlusManager.self) private var plusManager

    var body: some View {
        NavigationStack {
            ForumatePlusSection()
        }
        .onInAppPurchaseCompletion { _, result in
            if case let .success(.success(transaction)) = result {
                try? await plusManager.process(transaction)
                dismiss()
            }
        }
        #if os(macOS)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Label("Close", systemImage: "xmark.circle.fill")
                }
            }
        }
        #endif
    }
}

#Preview {
    NavigationStack {
        ForumatePlusSection()
    }
    .environment(PlusManager())
}

#Preview("Sheet") {
    ForumatePlusSectionSheet()
        .environment(PlusManager())
}
