//
//  OSPresentations.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: .sheet, .popover, .alert, DismissAction
//

import Combine
import Foundation
import OpenObservation
import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - DismissAction

struct DismissAction {
    let action: () -> Void

    init(action: @escaping () -> Void = {}) {
        self.action = action
    }

    func callAsFunction() {
        action()
    }
}

private struct OSDismissKey: EnvironmentKey {
    static let defaultValue = DismissAction()
}

extension EnvironmentValues {
    var dismiss: DismissAction {
        get { self[OSDismissKey.self] }
        set { self[OSDismissKey.self] = newValue }
    }
}

// MARK: - Root Modal Presenter

struct OSSheetItem: Identifiable {
    let id: UUID
    let content: AnyView
    let dismiss: () -> Void
}

struct OSAlertItem: Identifiable {
    let id: UUID
    let title: AnyView
    let message: AnyView?
    let actions: AnyView
    let dismiss: () -> Void
}

@MainActor
@OpenObservation.Observable
final class OSModalPresenter {
    var sheets: [OSSheetItem] = []
    var alerts: [OSAlertItem] = []

    func presentSheet(id: UUID, content: AnyView, dismiss: @escaping () -> Void) {
        if let idx = sheets.firstIndex(where: { $0.id == id }) {
            sheets[idx] = OSSheetItem(id: id, content: content, dismiss: dismiss)
        } else {
            sheets.append(OSSheetItem(id: id, content: content, dismiss: dismiss))
        }
    }

    func dismissSheet(id: UUID) {
        sheets.removeAll { $0.id == id }
    }

    func presentAlert(id: UUID, title: AnyView, message: AnyView?, actions: AnyView, dismiss: @escaping () -> Void) {
        if let idx = alerts.firstIndex(where: { $0.id == id }) {
            alerts[idx] = OSAlertItem(id: id, title: title, message: message, actions: actions, dismiss: dismiss)
        } else {
            alerts.append(OSAlertItem(id: id, title: title, message: message, actions: actions, dismiss: dismiss))
        }
    }

    func dismissAlert(id: UUID) {
        alerts.removeAll { $0.id == id }
    }
}

private struct OSModalPresenterKey: EnvironmentKey {
    static let defaultValue: OSModalPresenter? = nil
}

extension EnvironmentValues {
    var osModalPresenter: OSModalPresenter? {
        get { self[OSModalPresenterKey.self] }
        set { self[OSModalPresenterKey.self] = newValue }
    }
}

// MARK: - Alert Button Style

private struct OSAlertButtonStyle: PrimitiveButtonStyle {
    let onDismiss: () -> Void

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.trigger()
            onDismiss()
        } label: {
            configuration.label
                .font(configuration.role == .cancel ? .body.bold() : .body)
                .foregroundStyle(configuration.role == .destructive ? AnyShapeStyle(Color.red) : AnyShapeStyle(.tint))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Root Modal Host View

struct OSModalHostModifier: ViewModifier {
    @State private var presenter = OSModalPresenter()

    func body(content: Content) -> some View {
        ZStack {
            content
                .environment(\.osModalPresenter, presenter)

            // Presented Sheets
            ForEach(presenter.sheets) { sheet in
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                        .onTapGesture {
                            sheet.dismiss()
                        }

                    VStack(spacing: 0) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.4))
                            .frame(width: 36, height: 5)
                            .padding(.top, 8)
                            .padding(.bottom, 4)

                        sheet.content
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    #if canImport(UIKit)
                    .background(Color(uiColor: .systemBackground))
                    #else
                    .background(Color.white)
                    #endif
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 20)
                    .padding(.top, 24)
                    .ignoresSafeArea(.container, edges: .bottom)
                }
                .zIndex(100)
            }

            // Presented Alerts
            if let alert = presenter.alerts.last {
                ZStack {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()

                    VStack(spacing: 0) {
                        VStack(spacing: 8) {
                            alert.title
                                .font(.headline)
                                .multilineTextAlignment(.center)
                            if let message = alert.message {
                                message
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 18)

                        Divider()

                        Group(subviews: alert.actions) { subviews in
                            VStack(spacing: 0) {
                                let lastID = subviews.last?.id
                                ForEach(subviews) { subview in
                                    subview
                                        .buttonStyle(OSAlertButtonStyle(onDismiss: alert.dismiss))
                                    if subview.id != lastID {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }
                    .frame(width: 280)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(radius: 16)
                }
                .zIndex(200)
            }
        }
    }
}

// MARK: - Sheet & Popover Modifiers

private struct OSSheetModifier<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let onDismiss: (() -> Void)?
    let sheetContent: () -> SheetContent

    @Environment(\.osModalPresenter) private var presenter
    @Environment(\.self) private var environment
    @State private var sheetID = UUID()

    private func syncSheet(presented: Bool) {
        guard let presenter else { return }
        if presented {
            let close: () -> Void = {
                if isPresented {
                    isPresented = false
                    presenter.dismissSheet(id: sheetID)
                    onDismiss?()
                }
            }
            var sheetEnv = environment
            sheetEnv.osModalPresenter = presenter
            sheetEnv.dismiss = DismissAction(action: close)
            let view = AnyView(
                sheetContent()
                    .environment(\.self, sheetEnv)
            )
            presenter.presentSheet(id: sheetID, content: view, dismiss: close)
        } else {
            presenter.dismissSheet(id: sheetID)
        }
    }

    func body(content: Content) -> some View {
        content
            .onAppear {
                if isPresented {
                    syncSheet(presented: true)
                }
            }
            .onChange(of: isPresented) { _, newValue in
                syncSheet(presented: newValue)
            }
    }
}

extension View {
    func sheet<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        modifier(OSSheetModifier(isPresented: isPresented, onDismiss: onDismiss, sheetContent: content))
    }

    func popover<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: nil, content: content)
    }
}

// MARK: - Alert Modifiers

private struct OSAlertModifier<Actions: View, Message: View>: ViewModifier {
    let title: AnyView
    @Binding var isPresented: Bool
    let actions: () -> Actions
    let message: (() -> Message)?

    @Environment(\.osModalPresenter) private var presenter
    @Environment(\.self) private var environment
    @State private var alertID = UUID()

    private func syncAlert(presented: Bool) {
        guard let presenter else { return }
        if presented {
            let close: () -> Void = {
                isPresented = false
                presenter.dismissAlert(id: alertID)
            }
            let msgView = message.map { AnyView($0()) }
            let actView = AnyView(actions())
            presenter.presentAlert(
                id: alertID,
                title: title,
                message: msgView,
                actions: actView,
                dismiss: close
            )
        } else {
            presenter.dismissAlert(id: alertID)
        }
    }

    func body(content: Content) -> some View {
        content
            .onAppear {
                if isPresented {
                    syncAlert(presented: true)
                }
            }
            .onChange(of: isPresented) { _, newValue in
                syncAlert(presented: newValue)
            }
    }
}

extension View {
    func alert<A: View>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: @escaping () -> A
    ) -> some View {
        modifier(
            OSAlertModifier<A, EmptyView>(
                title: AnyView(Text(titleKey)),
                isPresented: isPresented,
                actions: actions,
                message: nil
            )
        )
    }

    func alert<A: View, M: View>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: @escaping () -> A,
        @ViewBuilder message: @escaping () -> M
    ) -> some View {
        modifier(
            OSAlertModifier<A, M>(
                title: AnyView(Text(titleKey)),
                isPresented: isPresented,
                actions: actions,
                message: message
            )
        )
    }

    func alert<E: LocalizedError, A: View>(
        isPresented: Binding<Bool>,
        error: E?,
        @ViewBuilder actions: @escaping () -> A
    ) -> some View {
        modifier(
            OSAlertModifier<A, Text>(
                title: AnyView(Text(verbatim: error?.errorDescription ?? "Error")),
                isPresented: isPresented,
                actions: actions,
                message: error?.failureReason.map { reason in { Text(verbatim: reason) } }
            )
        )
    }
}
