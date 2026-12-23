//
//  OSNavigation.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: TabView, NavigationStack, NavigationSplitView,
//  NavigationLink, navigationTitle, osToolbar, supportsMultipleWindows, openWindow
//

import Combine
import Foundation
import OpenObservation
import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - TabView & tabItem

private struct OSTabItemKey: ContainerValueKey {
    static let defaultValue: AnyView? = nil
}

extension ContainerValues {
    var osTabItem: AnyView? {
        get { self[OSTabItemKey.self] }
        set { self[OSTabItemKey.self] = newValue }
    }
}

private struct OSTabBarLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 3) {
            configuration.icon
                .font(.system(size: 20, weight: .medium))
            configuration.title
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1)
        }
    }
}

extension View {
    func tabItem<V: View>(@ViewBuilder _ label: () -> V) -> some View {
        containerValue(\.osTabItem, AnyView(label().labelStyle(OSTabBarLabelStyle())))
    }
}

struct TabView<Content: View>: View {
    let content: Content
    @State private var selectedIndex: Int = 0

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Group(subviews: content) { subviews in
            VStack(spacing: 0) {
                ZStack {
                    ForEach(Array(subviews.enumerated()), id: \.element.id) { index, subview in
                        subview
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .opacity(index == selectedIndex ? 1 : 0)
                            .allowsHitTesting(index == selectedIndex)
                            .zIndex(index == selectedIndex ? 1 : 0)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(spacing: 0) {
                    Divider()
                    HStack(spacing: 0) {
                        ForEach(Array(subviews.enumerated()), id: \.element.id) { index, subview in
                            let isSelected = (index == selectedIndex)
                            Button {
                                selectedIndex = index
                            } label: {
                                Group {
                                    if let item = subview.containerValues.osTabItem {
                                        item
                                    } else {
                                        Text("Tab \(index + 1)")
                                            .font(.caption2)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 8)
                                .padding(.bottom, 6)
                                .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .background(.regularMaterial)
            }
        }
    }
}

// MARK: - Navigation Title & Toolbar Preferences

enum OSNavigationTitleValue: Equatable {
    case none
    case localized(LocalizedStringKey)
    case plain(String)

    var isEmpty: Bool {
        if case .none = self { return true }
        return false
    }

    @ViewBuilder
    var textView: some View {
        switch self {
        case .none:
            EmptyView()
        case let .localized(key):
            Text(key)
        case let .plain(string):
            Text(verbatim: string)
        }
    }
}

struct OSNavigationTitleKey: PreferenceKey {
    static var defaultValue: OSNavigationTitleValue = .none
    static func reduce(value: inout OSNavigationTitleValue, nextValue: () -> OSNavigationTitleValue) {
        let next = nextValue()
        if !next.isEmpty {
            value = next
        }
    }
}

enum NavigationBarTitleDisplayMode: Equatable {
    case automatic
    case inline
    case large
}

struct OSToolbarPreferenceValue: Equatable {
    var id: AnyHashable
    var leading: AnyView?
    var trailing: AnyView?

    static let empty = OSToolbarPreferenceValue(id: "empty", leading: nil, trailing: nil)

    static func == (lhs: OSToolbarPreferenceValue, rhs: OSToolbarPreferenceValue) -> Bool {
        lhs.id == rhs.id
    }
}

struct OSToolbarKey: PreferenceKey {
    static var defaultValue: OSToolbarPreferenceValue = .empty
    static func reduce(value: inout OSToolbarPreferenceValue, nextValue: () -> OSToolbarPreferenceValue) {
        let next = nextValue()
        if next.id != OSToolbarPreferenceValue.empty.id {
            value = next
        }
    }
}

extension View {
    func navigationTitle(_ titleKey: LocalizedStringKey) -> some View {
        preference(key: OSNavigationTitleKey.self, value: .localized(titleKey))
    }

    func navigationTitle<S: StringProtocol>(_ title: S) -> some View {
        preference(key: OSNavigationTitleKey.self, value: .plain(String(title)))
    }

    func navigationBarTitleDisplayMode(_ displayMode: NavigationBarTitleDisplayMode) -> some View {
        self
    }

    func osToolbar<Leading: View, Trailing: View>(
        id: AnyHashable,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        preference(
            key: OSToolbarKey.self,
            value: OSToolbarPreferenceValue(
                id: id,
                leading: AnyView(leading()),
                trailing: AnyView(trailing())
            )
        )
    }

    func osToolbar<Trailing: View>(
        id: AnyHashable,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        preference(
            key: OSToolbarKey.self,
            value: OSToolbarPreferenceValue(
                id: id,
                leading: nil,
                trailing: AnyView(trailing())
            )
        )
    }
}

// MARK: - Navigation Chrome Bar

private struct OSNavigationChrome<Content: View>: View {
    let showBackButton: Bool
    let backTitle: String
    let onBack: (() -> Void)?
    let content: Content

    init(
        showBackButton: Bool,
        backTitle: String,
        onBack: (() -> Void)?,
        @ViewBuilder content: () -> Content
    ) {
        self.showBackButton = showBackButton
        self.backTitle = backTitle
        self.onBack = onBack
        self.content = content()
    }

    @State private var title: OSNavigationTitleValue = .none
    @State private var toolbar: OSToolbarPreferenceValue = .empty

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                // Centered Title
                title.textView
                    .font(.headline)
                    .lineLimit(1)
                    .padding(.horizontal, 88)

                HStack(spacing: 12) {
                    if let leading = toolbar.leading {
                        leading
                    } else if showBackButton, let onBack {
                        Button(action: onBack) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                Text(backTitle)
                                    .font(.body)
                            }
                            .foregroundStyle(.tint)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer(minLength: 0)

                    if let trailing = toolbar.trailing {
                        trailing
                    }
                }
                .padding(.horizontal, 16)
            }
            .frame(height: 44)
            .background(.regularMaterial)

            Divider()

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onPreferenceChange(OSNavigationTitleKey.self) { newTitle in
                    if newTitle != title {
                        title = newTitle
                    }
                }
                .onPreferenceChange(OSToolbarKey.self) { newToolbar in
                    if newToolbar != toolbar {
                        toolbar = newToolbar
                    }
                }
        }
    }
}

// MARK: - NavigationStack & Router

@MainActor
final class OSNavigationRouter: ObservableObject {
    @Published var pushedViews: [AnyView] = []
    private var destinationFactories: [ObjectIdentifier: (AnyHashable) -> AnyView?] = [:]

    func push(_ view: AnyView) {
        pushedViews.append(view)
    }

    func pop() {
        if !pushedViews.isEmpty {
            pushedViews.removeLast()
        }
    }

    func registerDestination<D: Hashable, V: View>(
        for type: D.Type,
        destination: @escaping (D) -> V
    ) {
        destinationFactories[ObjectIdentifier(type)] = { anyValue in
            guard let typed = anyValue.base as? D else { return nil }
            return AnyView(destination(typed))
        }
    }

    func resolveDestination(for value: AnyHashable) -> AnyView? {
        let baseType = ObjectIdentifier(type(of: value.base))
        if let factory = destinationFactories[baseType] {
            return factory(value)
        }
        for factory in destinationFactories.values {
            if let view = factory(value) {
                return view
            }
        }
        return nil
    }
}

private struct OSNavigationRouterKey: EnvironmentKey {
    static let defaultValue: OSNavigationRouter? = nil
}

private struct OSParentBackActionKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
    var osNavigationRouter: OSNavigationRouter? {
        get { self[OSNavigationRouterKey.self] }
        set { self[OSNavigationRouterKey.self] = newValue }
    }

    var osParentBackAction: (() -> Void)? {
        get { self[OSParentBackActionKey.self] }
        set { self[OSParentBackActionKey.self] = newValue }
    }
}

struct NavigationStack<PathElement: Hashable, Root: View>: View {
    private let pathBinding: Binding<[PathElement]>?
    private let root: Root
    @StateObject private var router = OSNavigationRouter()
    @Environment(\.osParentBackAction) private var parentBackAction

    init(@ViewBuilder root: () -> Root) where PathElement == Never {
        self.pathBinding = nil
        self.root = root()
    }

    init(path: Binding<[PathElement]>, @ViewBuilder root: () -> Root) {
        self.pathBinding = path
        self.root = root()
    }

    private var hasInternalPush: Bool {
        !router.pushedViews.isEmpty
    }

    private var hasPathPush: Bool {
        !(pathBinding?.wrappedValue.isEmpty ?? true)
    }

    private var canGoBack: Bool {
        hasInternalPush || hasPathPush || parentBackAction != nil
    }

    private func handleBack() {
        if !router.pushedViews.isEmpty {
            router.pop()
        } else if let pathBinding, !pathBinding.wrappedValue.isEmpty {
            pathBinding.wrappedValue.removeLast()
        } else {
            parentBackAction?()
        }
    }

    var body: some View {
        ZStack {
            OSNavigationChrome(
                showBackButton: parentBackAction != nil,
                backTitle: "Back",
                onBack: parentBackAction
            ) {
                root
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity((hasInternalPush || hasPathPush) ? 0 : 1)
            .allowsHitTesting(!hasInternalPush && !hasPathPush)

            if let pathBinding, let last = pathBinding.wrappedValue.last {
                OSNavigationChrome(
                    showBackButton: true,
                    backTitle: "Back",
                    onBack: handleBack
                ) {
                    if let resolved = router.resolveDestination(for: AnyHashable(last)) {
                        resolved
                    } else {
                        PlaceholderView(text: "Unavailable")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                #if canImport(UIKit)
                .background(Color(uiColor: .systemBackground))
                #endif
                .zIndex(1)
            }

            if let top = router.pushedViews.last {
                OSNavigationChrome(
                    showBackButton: true,
                    backTitle: "Back",
                    onBack: handleBack
                ) {
                    top
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                #if canImport(UIKit)
                .background(Color(uiColor: .systemBackground))
                #endif
                .zIndex(2)
            }
        }
        .environment(\.osNavigationRouter, router)
        .environment(\.osParentBackAction, nil)
    }
}

extension View {
    func navigationDestination<D: Hashable, C: View>(
        for data: D.Type,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View {
        modifier(OSNavigationDestinationModifier(dataType: data, destination: destination))
    }
}

private struct OSNavigationDestinationModifier<D: Hashable, Dest: View>: ViewModifier {
    let dataType: D.Type
    let destination: (D) -> Dest
    @Environment(\.osNavigationRouter) private var router

    func body(content: Content) -> some View {
        let _ = router?.registerDestination(for: dataType, destination: destination)
        return content
    }
}

// MARK: - NavigationLink

struct NavigationLink<Label: View>: View {
    private enum Target {
        case value(AnyHashable)
        case destination(() -> AnyView)
    }

    private let target: Target
    private let label: Label

    @Environment(\.osListSelection) private var listSelection
    @Environment(\.osNavigationRouter) private var router

    init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) {
        if let value {
            self.target = .value(AnyHashable(value))
        } else {
            self.target = .destination { AnyView(EmptyView()) }
        }
        self.label = label()
    }

    init<Destination: View>(
        @ViewBuilder destination: @escaping () -> Destination,
        @ViewBuilder label: () -> Label
    ) {
        self.target = .destination { AnyView(destination()) }
        self.label = label()
    }

    init<Destination: View>(
        destination: Destination,
        @ViewBuilder label: () -> Label
    ) {
        self.target = .destination { AnyView(destination) }
        self.label = label()
    }

    var body: some View {
        Button {
            switch target {
            case let .value(val):
                if let listSelection {
                    listSelection.selectAction(val)
                }
            case let .destination(builder):
                router?.push(builder())
            }
        } label: {
            HStack(spacing: 8) {
                label
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - NavigationSplitView

enum NavigationSplitViewVisibility: Equatable {
    case automatic
    case all
    case doubleColumn
    case detailOnly
}

enum NavigationSplitViewColumn: Equatable {
    case sidebar
    case content
    case detail
}

enum NavigationSplitViewStyleKind: Equatable {
    case automatic
    case balanced
    case prominentDetail
}

extension View {
    func navigationSplitViewStyle(_ style: NavigationSplitViewStyleKind) -> some View {
        self
    }
}

@MainActor
final class OSSplitNavigationController: ObservableObject {
    @Published var hasSidebarSelection = false
    private var clearSelectionAction: (() -> Void)?

    func didSelectSidebarItem(clearSelection: @escaping () -> Void) {
        clearSelectionAction = clearSelection
        hasSidebarSelection = true
    }

    func goBackToSidebar() {
        hasSidebarSelection = false
        clearSelectionAction?()
        clearSelectionAction = nil
    }
}

private struct OSSplitControllerKey: EnvironmentKey {
    static let defaultValue: OSSplitNavigationController? = nil
}

extension EnvironmentValues {
    var osSplitController: OSSplitNavigationController? {
        get { self[OSSplitControllerKey.self] }
        set { self[OSSplitControllerKey.self] = newValue }
    }
}

struct NavigationSplitView<Sidebar: View, Content: View, Detail: View>: View {
    private let columnVisibility: Binding<NavigationSplitViewVisibility>
    private let preferredCompactColumn: Binding<NavigationSplitViewColumn>?
    private let sidebar: Sidebar
    private let content: Content?
    private let detail: Detail
    private let isThreeColumn: Bool

    @StateObject private var splitController = OSSplitNavigationController()

    init(
        columnVisibility: Binding<NavigationSplitViewVisibility> = .constant(.automatic),
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder detail: () -> Detail
    ) where Content == EmptyView {
        self.columnVisibility = columnVisibility
        self.preferredCompactColumn = nil
        self.sidebar = sidebar()
        self.content = nil
        self.detail = detail()
        self.isThreeColumn = false
    }

    init(
        columnVisibility: Binding<NavigationSplitViewVisibility> = .constant(.automatic),
        preferredCompactColumn: Binding<NavigationSplitViewColumn>,
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder content: () -> Content,
        @ViewBuilder detail: () -> Detail
    ) {
        self.columnVisibility = columnVisibility
        self.preferredCompactColumn = preferredCompactColumn
        self.sidebar = sidebar()
        self.content = content()
        self.detail = detail()
        self.isThreeColumn = true
    }

    var body: some View {
        Group {
            if isThreeColumn {
                threeColumnCompactBody
            } else {
                twoColumnCompactBody
            }
        }
        .environment(\.osSplitController, splitController)
    }

    @ViewBuilder
    private var twoColumnCompactBody: some View {
        if splitController.hasSidebarSelection {
            detail
                .environment(\.osParentBackAction) {
                    splitController.goBackToSidebar()
                }
        } else {
            OSNavigationChrome(showBackButton: false, backTitle: "", onBack: nil) {
                sidebar
            }
        }
    }

    @ViewBuilder
    private var threeColumnCompactBody: some View {
        if preferredCompactColumn?.wrappedValue == .detail {
            OSNavigationChrome(
                showBackButton: true,
                backTitle: "Back",
                onBack: {
                    preferredCompactColumn?.wrappedValue = .content
                }
            ) {
                detail
            }
        } else if splitController.hasSidebarSelection, let content {
            content
                .environment(\.osParentBackAction) {
                    preferredCompactColumn?.wrappedValue = .sidebar
                    splitController.goBackToSidebar()
                }
        } else {
            OSNavigationChrome(showBackButton: false, backTitle: "", onBack: nil) {
                sidebar
            }
        }
    }
}

// MARK: - Window Environment Stubs (iOS single-window OpenSwiftUI)

struct OpenWindowAction {
    func callAsFunction(id: String) {}
    func callAsFunction<D: Codable & Hashable>(value: D) {}
    func callAsFunction<D: Codable & Hashable>(id: String, value: D) {}
}

private struct OSSupportsMultipleWindowsKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

private struct OSOpenWindowKey: EnvironmentKey {
    static let defaultValue = OpenWindowAction()
}

extension EnvironmentValues {
    var supportsMultipleWindows: Bool {
        get { self[OSSupportsMultipleWindowsKey.self] }
        set { self[OSSupportsMultipleWindowsKey.self] = newValue }
    }

    var openWindow: OpenWindowAction {
        get { self[OSOpenWindowKey.self] }
        set { self[OSOpenWindowKey.self] = newValue }
    }
}
