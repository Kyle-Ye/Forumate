//
//  IconSelectorSection.swift
//  Forumate
//
//  Created by Kyle on 2023/7/30.
//

#if os(iOS) || os(tvOS)
import os.log
import SwiftUI

struct IconSelectorSection: View {
    private static let logger = Logger(subsystem: Logger.subsystem, category: "IconSelectorSection")

    @Environment(PlusManager.self) private var plusManager
    @State private var currentIcon = Icon.current
    @State private var showAlert = false
    @State private var iconError: IconError?
    @State private var presentSubscription = false

    #if os(tvOS)
    private let columns = [GridItem(.adaptive(minimum: 450, maximum: 500))]
    #else
    private let columns = [GridItem(.adaptive(minimum: 125, maximum: 300))]
    #endif

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns) {
                ForEach(Icon.allCases) { icon in
                    VStack {
                        Button {
                            select(icon)
                        } label: {
                            Image(icon.iconName)
                                .resizable()
                                .scaledToFit()
                                .clipShape(.rect(cornerRadius: 24))
                                .overlay(alignment: .bottomTrailing) {
                                    if icon == currentIcon {
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.title2)
                                            .foregroundStyle(.white, .green)
                                            .padding(8)
                                    }
                                }
                        }
                        .accessibilityLabel(icon.author.name)
                        .accessibilityAddTraits(icon == currentIcon ? .isSelected : [])
                        ContributorView(info: icon.author)
                    }
                }
            }
            .buttonStyle(.borderless)
            .padding()
        }
        .alert(isPresented: $showAlert, error: iconError) {
            Button("OK") {}
            Button("Learn more about Forumate+") {
                presentSubscription = true
            }
        }
        .sheet(isPresented: $presentSubscription) {
            ForumatePlusSectionSheet()
        }
    }

    private func select(_ icon: Icon) {
        Task {
            do {
                guard plusManager.plusEntitlement else { throw PlusError.plusOnlyFeature }
                try await UIApplication.shared.setAlternateIconName(icon == .primary ? nil : icon.appIconName)
                currentIcon = icon
            } catch {
                iconError = IconError(underlying: error)
                showAlert = true
                Self.logger.error("\(error.localizedDescription, privacy: .public) - Icon name: \(icon.iconName, privacy: .public)")
            }
        }
    }

    private struct IconError: LocalizedError {
        let underlying: any Error
        var errorDescription: String? { underlying.localizedDescription }
    }
}

extension IconSelectorSection {
    enum Icon: Int, CaseIterable, Identifiable {
        case primary = 0
        case alt1

        var id: Int { rawValue }

        @MainActor
        static var current: Icon {
            let name = UIApplication.shared.alternateIconName
            return allCases.first { $0.appIconName == name } ?? .primary
        }

        var appIconName: String {
            switch self {
            case .primary:
                #if os(tvOS)
                "App Icon"
                #else
                "AppIcon"
                #endif
            case .alt1:
                "AppIconAlternate\(rawValue)"
            }
        }

        var iconName: String {
            "icon\(rawValue)"
        }

        var author: ContributorInfo {
            switch self {
            case .primary: .frad
            case .alt1: .kyle
            }
        }
    }
}

#Preview {
    IconSelectorSection()
        .environment(PlusManager())
}
#endif
