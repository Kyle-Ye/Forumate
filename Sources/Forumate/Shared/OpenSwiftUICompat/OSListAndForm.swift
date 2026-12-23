//
//  OSListAndForm.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: List, Form, ListStyle, FormStyle, .searchable, .swipeActions
//

import Foundation
import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - ListStyle & FormStyle

enum OSListStyle: Equatable {
    case automatic
    case insetGrouped
    case plain
}

enum OSFormStyle: Equatable {
    case automatic
    case grouped
}

private struct OSListStyleKey: EnvironmentKey {
    static let defaultValue: OSListStyle = .insetGrouped
}

extension EnvironmentValues {
    var osListStyle: OSListStyle {
        get { self[OSListStyleKey.self] }
        set { self[OSListStyleKey.self] = newValue }
    }
}

extension View {
    func listStyle(_ style: OSListStyle) -> some View {
        environment(\.osListStyle, style)
    }

    func formStyle(_ style: OSFormStyle) -> some View {
        self
    }
}

// MARK: - List Selection Environment

final class OSListSelectionHandler {
    let selectAction: (AnyHashable) -> Void
    let isSelectedCheck: (AnyHashable) -> Bool

    init(
        selectAction: @escaping (AnyHashable) -> Void,
        isSelectedCheck: @escaping (AnyHashable) -> Bool
    ) {
        self.selectAction = selectAction
        self.isSelectedCheck = isSelectedCheck
    }
}

private struct OSListSelectionKey: EnvironmentKey {
    static let defaultValue: OSListSelectionHandler? = nil
}

extension EnvironmentValues {
    var osListSelection: OSListSelectionHandler? {
        get { self[OSListSelectionKey.self] }
        set { self[OSListSelectionKey.self] = newValue }
    }
}

// MARK: - List

struct List<SelectionValue, Content: View>: View {
    private let content: Content
    private let selectionHandlerBuilder: ((OSSplitNavigationController?) -> OSListSelectionHandler?)?

    @Environment(\.osListStyle) private var listStyle
    @Environment(\.osSplitController) private var splitController

    init(@ViewBuilder content: () -> Content) where SelectionValue == Never {
        self.content = content()
        self.selectionHandlerBuilder = nil
    }

    init(
        selection: Binding<SelectionValue?>,
        @ViewBuilder content: () -> Content
    ) where SelectionValue: Hashable {
        self.content = content()
        self.selectionHandlerBuilder = { splitController in
            OSListSelectionHandler(
                selectAction: { value in
                    if let typed = value.base as? SelectionValue {
                        selection.wrappedValue = typed
                        splitController?.didSelectSidebarItem {
                            selection.wrappedValue = nil
                        }
                    }
                },
                isSelectedCheck: { value in
                    guard let current = selection.wrappedValue,
                          let typed = value.base as? SelectionValue
                    else { return false }
                    return current == typed
                }
            )
        }
    }

    init<Data: RandomAccessCollection, RowContent: View>(
        _ data: Data,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where SelectionValue == Never, Data.Element: Identifiable, Content == ForEach<Data, Data.Element.ID, RowContent> {
        self.content = ForEach(data, content: rowContent)
        self.selectionHandlerBuilder = nil
    }

    var body: some View {
        let handler = selectionHandlerBuilder?(splitController)
        Group {
            if listStyle == .plain {
                plainBody
            } else {
                insetGroupedBody
            }
        }
        .environment(\.osListSelection, handler)
    }

    private var insetGroupedBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Group(sections: content) { sections in
                    ForEach(sections) { section in
                        VStack(alignment: .leading, spacing: 0) {
                            if !section.header.isEmpty {
                                HStack {
                                    section.header
                                    Spacer(minLength: 0)
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 6)
                            }

                            if !section.content.isEmpty {
                                let lastID = section.content.last?.id
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(section.content) { row in
                                        row
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 11)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        if row.id != lastID {
                                            Divider()
                                                .padding(.leading, 16)
                                        }
                                    }
                                }
                                #if canImport(UIKit)
                                .background(Color(uiColor: .secondarySystemGroupedBackground))
                                #else
                                .background(Color.white)
                                #endif
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }

                            if !section.footer.isEmpty {
                                HStack {
                                    section.footer
                                    Spacer(minLength: 0)
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 16)
                                .padding(.top, 6)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        #if canImport(UIKit)
        .background(Color(uiColor: .systemGroupedBackground))
        #endif
    }

    private var plainBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Group(sections: content) { sections in
                    ForEach(sections) { section in
                        VStack(alignment: .leading, spacing: 0) {
                            if !section.header.isEmpty {
                                HStack {
                                    section.header
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 16)
                            }

                            ForEach(section.content) { row in
                                row
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Divider()
                                    .padding(.leading, 16)
                            }

                            if !section.footer.isEmpty {
                                HStack {
                                    section.footer
                                    Spacer(minLength: 0)
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 6)
                            }
                        }
                    }
                }
            }
        }
        #if canImport(UIKit)
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}

// MARK: - Form

struct Form<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        List {
            content
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Searchable

enum SearchFieldPlacement {
    case automatic
    case sidebar
    case navigationBarDrawer
}

extension View {
    func searchable(text: Binding<String>) -> some View {
        OSSearchableContainer(text: text, content: self)
    }

    func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic
    ) -> some View {
        OSSearchableContainer(text: text, content: self)
    }
}

private struct OSSearchableContainer<Content: View>: View {
    @Binding var text: String
    let content: Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search", text: $text, prompt: Text("Search"))
                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            #if canImport(UIKit)
            .background(Color(uiColor: .secondarySystemFill), in: RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(uiColor: .systemGroupedBackground))
            #endif

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - SwipeActions

extension View {
    func swipeActions<T: View>(
        edge: HorizontalEdge = .trailing,
        allowsFullSwipe: Bool = true,
        @ViewBuilder content: () -> T
    ) -> some View {
        self
    }
}
