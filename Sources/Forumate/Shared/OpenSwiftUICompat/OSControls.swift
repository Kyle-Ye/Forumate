//
//  OSControls.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: TextField, AsyncImage (fixed), WebImage (SDWebImage),
//  HFlow, ColorPicker, ShareLink, EditButton, ContentUnavailableView, AcknowKit replacement
//

import Foundation
import OpenSwiftUI
import SDWebImage
#if canImport(UIKit)
import UIKit
#endif

// MARK: - SubmitLabel & onSubmit

enum SubmitLabel: Equatable {
    case done
    case go
    case send
    case join
    case route
    case search
    case `return`
    case next
    case `continue`

    #if canImport(UIKit)
    var uiReturnKeyType: UIReturnKeyType {
        switch self {
        case .done: .done
        case .go: .go
        case .send: .send
        case .join: .join
        case .route: .route
        case .search: .search
        case .return: .default
        case .next: .next
        case .continue: .continue
        }
    }
    #endif
}

private struct OSSubmitLabelKey: EnvironmentKey {
    static let defaultValue: SubmitLabel = .return
}

private struct OSOnSubmitKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
    var osSubmitLabel: SubmitLabel {
        get { self[OSSubmitLabelKey.self] }
        set { self[OSSubmitLabelKey.self] = newValue }
    }

    var osOnSubmit: (() -> Void)? {
        get { self[OSOnSubmitKey.self] }
        set { self[OSOnSubmitKey.self] = newValue }
    }
}

extension View {
    func submitLabel(_ submitLabel: SubmitLabel) -> some View {
        environment(\.osSubmitLabel, submitLabel)
    }

    func onSubmit(_ action: @escaping () -> Void) -> some View {
        environment(\.osOnSubmit, action)
    }
}

// MARK: - TextField (UIKit-backed)

struct TextField: View {
    private let placeholder: String
    @Binding private var text: String
    @Environment(\.osSubmitLabel) private var submitLabel
    @Environment(\.osOnSubmit) private var onSubmit

    init(_ title: String, text: Binding<String>, prompt: Text? = nil) {
        self.placeholder = title
        self._text = text
    }

    @_disfavoredOverload
    init(_ titleKey: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) {
        let mirror = Mirror(reflecting: titleKey)
        if let key = mirror.children.first(where: { $0.label == "key" })?.value as? String {
            self.placeholder = NSLocalizedString(key, comment: "")
        } else {
            self.placeholder = ""
        }
        self._text = text
    }

    var body: some View {
        #if canImport(UIKit)
        OSTextFieldRepresentable(
            placeholder: placeholder,
            text: $text,
            returnKeyType: submitLabel.uiReturnKeyType,
            onSubmit: onSubmit
        )
        .frame(height: 32)
        #else
        Text(text.isEmpty ? placeholder : text)
        #endif
    }
}

#if canImport(UIKit)
private struct OSTextFieldRepresentable: UIViewRepresentable {
    let placeholder: String
    @Binding var text: String
    let returnKeyType: UIReturnKeyType
    let onSubmit: (() -> Void)?

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: OSTextFieldRepresentable

        init(_ parent: OSTextFieldRepresentable) {
            self.parent = parent
        }

        @objc func textDidChange(_ sender: UITextField) {
            let newValue = sender.text ?? ""
            if parent.text != newValue {
                parent.text = newValue
            }
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            parent.onSubmit?()
            return true
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.text = text
        field.returnKeyType = returnKeyType
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.clearButtonMode = .whileEditing
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.textDidChange(_:)), for: .editingChanged)
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if uiView.text != text {
            uiView.text = text
        }
        if uiView.returnKeyType != returnKeyType {
            uiView.returnKeyType = returnKeyType
        }
    }
}
#endif

// MARK: - Fixed AsyncImage (shadows OpenSwiftUI.AsyncImage to avoid AsyncImage.swift:499 bug)

struct AsyncImage<Content: View>: View {
    private let url: URL?
    private let contentBuilder: (Image) -> AnyView
    private let placeholderBuilder: () -> AnyView

    #if canImport(UIKit)
    @State private var loadedImage: UIImage?
    #endif

    init<I: View, P: View>(
        url: URL?,
        scale: CGFloat = 1,
        @ViewBuilder content: @escaping (Image) -> I,
        @ViewBuilder placeholder: @escaping () -> P
    ) where Content == AnyView {
        self.url = url
        self.contentBuilder = { AnyView(content($0)) }
        self.placeholderBuilder = { AnyView(placeholder()) }
    }

    var body: some View {
        Group {
            #if canImport(UIKit)
            if let loadedImage {
                contentBuilder(Image(uiImage: loadedImage))
            } else {
                placeholderBuilder()
            }
            #else
            placeholderBuilder()
            #endif
        }
        .task(id: url) {
            await load()
        }
    }

    @MainActor
    private func load() async {
        #if canImport(UIKit)
        guard let url else {
            loadedImage = nil
            return
        }
        let image: UIImage? = await withCheckedContinuation { continuation in
            SDWebImageManager.shared.loadImage(
                with: url,
                options: [.retryFailed],
                progress: nil
            ) { img, _, _, _, finished, _ in
                if finished {
                    continuation.resume(returning: img)
                }
            }
        }
        if let image {
            loadedImage = image
            return
        }
        if let (data, _) = try? await URLSession.shared.data(from: url),
           let fallback = UIImage(data: data)
        {
            loadedImage = fallback
        }
        #endif
    }
}

// MARK: - WebImage (SDWebImage + SVG support, replaces SDWebImageSwiftUI)

struct WebImage<Content: View, Placeholder: View>: View {
    let url: URL?
    let content: (Image) -> Content
    let placeholder: () -> Placeholder

    #if canImport(UIKit)
    @State private var uiImage: UIImage?
    #endif

    init(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
    }

    var body: some View {
        Group {
            #if canImport(UIKit)
            if let uiImage {
                content(Image(uiImage: uiImage))
            } else {
                placeholder()
            }
            #else
            placeholder()
            #endif
        }
        .task(id: url) {
            await loadImage()
        }
    }

    @MainActor
    private func loadImage() async {
        #if canImport(UIKit)
        guard let url else {
            uiImage = nil
            return
        }
        let result: UIImage? = await withCheckedContinuation { continuation in
            SDWebImageManager.shared.loadImage(
                with: url,
                options: [.retryFailed],
                progress: nil
            ) { img, _, _, _, finished, _ in
                if finished {
                    continuation.resume(returning: img)
                }
            }
        }
        if let result {
            uiImage = result
        }
        #endif
    }
}

// MARK: - HFlow (replaces SwiftUI-Flow using OpenSwiftUICore.Layout)

struct HFlow: Layout {
    var alignment: VerticalAlignment
    var itemSpacing: CGFloat
    var rowSpacing: CGFloat

    init(
        alignment: VerticalAlignment = .center,
        itemSpacing: CGFloat = 8,
        rowSpacing: CGFloat = 8
    ) {
        self.alignment = alignment
        self.itemSpacing = itemSpacing
        self.rowSpacing = rowSpacing
    }

    init(
        alignment: VerticalAlignment = .center,
        spacing: CGFloat
    ) {
        self.alignment = alignment
        self.itemSpacing = spacing
        self.rowSpacing = spacing
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentRowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0, currentX + itemSpacing + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, currentX)
                totalHeight += currentRowHeight + rowSpacing
                currentX = size.width
                currentRowHeight = size.height
            } else {
                if currentX > 0 { currentX += itemSpacing }
                currentX += size.width
                currentRowHeight = max(currentRowHeight, size.height)
            }
        }
        maxRowWidth = max(maxRowWidth, currentX)
        totalHeight += currentRowHeight
        return CGSize(width: min(maxRowWidth, maxWidth), height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var currentRowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX, currentX + itemSpacing + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += currentRowHeight + rowSpacing
                currentRowHeight = 0
            }
            if currentX > bounds.minX {
                currentX += itemSpacing
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(size)
            )
            currentX += size.width
            currentRowHeight = max(currentRowHeight, size.height)
        }
    }
}

// MARK: - ColorPicker (UIKit UIColorPickerViewController)

struct ColorPicker: View {
    let titleKey: LocalizedStringKey
    @Binding var selection: Color
    let supportsOpacity: Bool

    #if canImport(UIKit)
    @State private var delegateHolder = ColorPickerDelegateHolder()
    #endif

    init(_ titleKey: LocalizedStringKey, selection: Binding<Color>, supportsOpacity: Bool = true) {
        self.titleKey = titleKey
        self._selection = selection
        self.supportsOpacity = supportsOpacity
    }

    var body: some View {
        Button {
            #if canImport(UIKit)
            let picker = UIColorPickerViewController()
            picker.selectedColor = UIColor(selection)
            picker.supportsAlpha = supportsOpacity
            delegateHolder.onColorChange = { uiColor in
                selection = Color(uiColor: uiColor)
            }
            picker.delegate = delegateHolder
            UIApplication.osTopViewController?.present(picker, animated: true)
            #endif
        } label: {
            HStack {
                Text(titleKey)
                Spacer()
                Circle()
                    .fill(selection)
                    .frame(width: 26, height: 26)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#if canImport(UIKit)
private final class ColorPickerDelegateHolder: NSObject, UIColorPickerViewControllerDelegate {
    var onColorChange: ((UIColor) -> Void)?

    func colorPickerViewControllerDidSelectColor(_ viewController: UIColorPickerViewController) {
        onColorChange?(viewController.selectedColor)
    }

    func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
        onColorChange?(viewController.selectedColor)
    }
}
#endif

// MARK: - ShareLink (UIKit UIActivityViewController)

struct ShareLink: View {
    let item: URL

    init(item: URL) {
        self.item = item
    }

    var body: some View {
        Button {
            #if canImport(UIKit)
            let vc = UIActivityViewController(activityItems: [item], applicationActivities: nil)
            UIApplication.osTopViewController?.present(vc, animated: true)
            #endif
        } label: {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.tint)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - EditButton

struct EditButton: View {
    var body: some View {
        EmptyView()
    }
}

// MARK: - ContentUnavailableView

struct ContentUnavailableView: View {
    let title: LocalizedStringKey
    let systemImage: String

    init(_ title: LocalizedStringKey, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - AcknowKit Replacement

struct AcknowLibrary {
    enum License: String {
        case mit = "MIT"
        case apache = "Apache 2.0"
        case bsd = "BSD"
        case other = "Other"
    }

    struct Item: Identifiable, Hashable {
        var id: String { title }
        let title: String
        let text: String?
        let author: String?
        let license: License?
        let repository: URL?

        init(
            title: String,
            text: String? = nil,
            author: String? = nil,
            license: License? = nil,
            repository: URL? = nil
        ) {
            self.title = title
            self.text = text
            self.author = author
            self.license = license
            self.repository = repository
        }
    }

    let items: [Item]
    let header: String?

    init(items: [Item], header: String? = nil) {
        self.items = items
        self.header = header
    }
}

struct AcknowLibrarySection: View {
    let library: AcknowLibrary

    var body: some View {
        Section {
            ForEach(library.items) { item in
                NavigationLink {
                    AcknowItemDetailView(item: item)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.title)
                                .font(.body)
                            if let author = item.author {
                                Text(verbatim: author)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if let license = item.license {
                            Text(verbatim: license.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            if let header = library.header {
                Text(verbatim: header)
            }
        }
    }
}

private struct AcknowItemDetailView: View {
    let item: AcknowLibrary.Item

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let author = item.author {
                    Text(verbatim: "Author: \(author)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let license = item.license {
                    Text(verbatim: "License: \(license.rawValue)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let repo = item.repository {
                    Link(destination: repo) {
                        HStack(spacing: 6) {
                            Image(systemName: "link")
                            Text(verbatim: repo.absoluteString)
                                .lineLimit(1)
                        }
                        .font(.subheadline)
                    }
                }
                if let text = item.text {
                    Divider()
                    Text(verbatim: text)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.primary)
                }
            }
            .padding(16)
        }
        .navigationTitle(item.title)
    }
}

// MARK: - Safe Menu Picker Row (avoids OpenSwiftUI PopUpButton EmptyView / NavigationLinkPickerStyle crash)

struct OSSettingMenuPicker<Value: Hashable>: View {
    let title: LocalizedStringKey
    let options: [Value]
    @Binding var selection: Value
    let labelForValue: (Value) -> String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Menu {
                ForEach(options, id: \.self) { option in
                    Button {
                        selection = option
                    } label: {
                        if option == selection {
                            Text(verbatim: "✓ \(labelForValue(option))")
                        } else {
                            Text(verbatim: labelForValue(option))
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(verbatim: labelForValue(selection))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .fixedSize()
            }
            .fixedSize()
        }
    }
}

// MARK: - UIApplication Top VC Helper

#if canImport(UIKit)
extension UIApplication {
    static var osTopViewController: UIViewController? {
        guard let windowScene = shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            ?? shared.connectedScenes.first as? UIWindowScene,
              var top = windowScene.windows.first(where: \.isKeyWindow)?.rootViewController
            ?? windowScene.windows.first?.rootViewController
        else { return nil }
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}
#endif
