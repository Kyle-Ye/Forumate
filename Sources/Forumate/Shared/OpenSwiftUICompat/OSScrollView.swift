//
//  OSScrollView.swift
//  Forumate
//
//  OpenSwiftUI 0.27.0 iOS compatibility: ScrollView, LazyVStack, LazyVGrid, GridItem
//

import Foundation
import OpenSwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - ScrollBounceBehavior

enum ScrollBounceBehavior: Equatable {
    case automatic
    case always
    case basedOnSize
}

private struct OSScrollBounceBehaviorKey: EnvironmentKey {
    static let defaultValue: ScrollBounceBehavior = .automatic
}

extension EnvironmentValues {
    var osScrollBounceBehavior: ScrollBounceBehavior {
        get { self[OSScrollBounceBehaviorKey.self] }
        set { self[OSScrollBounceBehaviorKey.self] = newValue }
    }
}

extension View {
    func scrollBounceBehavior(_ behavior: ScrollBounceBehavior) -> some View {
        environment(\.osScrollBounceBehavior, behavior)
    }
}

// MARK: - ScrollView

private struct OSScrollContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct ScrollView<Content: View>: View {
    let content: Content
    @Environment(\.osScrollBounceBehavior) private var bounceBehavior

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        #if canImport(UIKit)
        OSScrollViewRepresentable(
            alwaysBounceVertical: bounceBehavior != .basedOnSize,
            content: content
        )
        #else
        content
        #endif
    }
}

#if canImport(UIKit)
private final class OSScrollContainerView: UIScrollView {
    let hostingController: UIHostingController<AnyView>
    var reportedHeight: CGFloat = 0
    private var lastLayoutWidth: CGFloat = 0

    init(rootView: AnyView) {
        self.hostingController = UIHostingController(rootView: rootView)
        super.init(frame: .zero)
        backgroundColor = .clear
        keyboardDismissMode = .interactive
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        hostingController.safeAreaRegions = []
        hostingController.view.backgroundColor = .clear
        hostingController.view.translatesAutoresizingMaskIntoConstraints = true
        addSubview(hostingController.view)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateHostedLayout(forceMeasure: abs(bounds.width - lastLayoutWidth) > 0.5)
    }

    func updateHostedLayout(forceMeasure: Bool = false) {
        let width = bounds.width
        guard width > 0 else { return }
        lastLayoutWidth = width

        let measured = hostingController.sizeThatFits(
            in: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        )
        let targetHeight = max(measured.height, reportedHeight, 1)
        let targetSize = CGSize(width: width, height: targetHeight)

        if abs(hostingController.view.frame.width - width) > 0.5
            || abs(hostingController.view.frame.height - targetHeight) > 0.5
            || forceMeasure
        {
            hostingController.view.frame = CGRect(origin: .zero, size: targetSize)
            hostingController.view.setNeedsLayout()
        }
        if abs(contentSize.width - targetSize.width) > 0.5
            || abs(contentSize.height - targetSize.height) > 0.5
        {
            contentSize = targetSize
        }
    }
}

private struct OSScrollViewRepresentable<Content: View>: UIViewRepresentable {
    let alwaysBounceVertical: Bool
    let content: Content

    final class Coordinator {
        weak var scrollView: OSScrollContainerView?
        private var pendingUpdate = false

        func didUpdateHeight(_ newHeight: CGFloat) {
            guard newHeight.isFinite, newHeight >= 0 else { return }
            guard let scrollView else { return }
            if abs(scrollView.reportedHeight - newHeight) > 0.5 {
                scrollView.reportedHeight = newHeight
                guard !pendingUpdate else { return }
                pendingUpdate = true
                DispatchQueue.main.async { [weak self, weak scrollView] in
                    self?.pendingUpdate = false
                    scrollView?.updateHostedLayout()
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func wrappedRootView(environment: EnvironmentValues, coordinator: Coordinator) -> AnyView {
        AnyView(
            content
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: OSScrollContentHeightKey.self, value: proxy.size.height)
                    }
                )
                .onPreferenceChange(OSScrollContentHeightKey.self) { height in
                    coordinator.didUpdateHeight(height)
                }
                .environment(\.self, environment)
        )
    }

    func makeUIView(context: Context) -> OSScrollContainerView {
        let root = wrappedRootView(environment: context.environment, coordinator: context.coordinator)
        let view = OSScrollContainerView(rootView: root)
        view.alwaysBounceVertical = alwaysBounceVertical
        context.coordinator.scrollView = view
        return view
    }

    func updateUIView(_ uiView: OSScrollContainerView, context: Context) {
        context.coordinator.scrollView = uiView
        uiView.alwaysBounceVertical = alwaysBounceVertical
        uiView.hostingController.rootView = wrappedRootView(
            environment: context.environment,
            coordinator: context.coordinator
        )
        uiView.updateHostedLayout()
    }
}
#endif

// MARK: - LazyVStack

struct LazyVStack<Content: View>: View {
    let alignment: HorizontalAlignment
    let spacing: CGFloat?
    let content: Content

    init(
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: alignment, spacing: spacing) {
            content
        }
    }
}

// MARK: - GridItem & LazyVGrid

struct GridItem {
    enum Size {
        case fixed(CGFloat)
        case flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity)
        case adaptive(minimum: CGFloat, maximum: CGFloat = .infinity)
    }

    var size: Size
    var spacing: CGFloat?
    var alignment: Alignment?

    init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {
        self.size = size
        self.spacing = spacing
        self.alignment = alignment
    }
}

struct LazyVGrid<Content: View>: View {
    let columns: [GridItem]
    let alignment: HorizontalAlignment
    let spacing: CGFloat?
    let content: Content

    init(
        columns: [GridItem],
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.columns = columns
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        OSGridLayout(columns: columns, rowSpacing: spacing ?? 8) {
            content
        }
    }
}

private struct OSGridLayout: Layout {
    let columns: [GridItem]
    let rowSpacing: CGFloat

    private func resolvedColumnCount(availableWidth: CGFloat) -> Int {
        guard let first = columns.first else { return 1 }
        switch first.size {
        case let .adaptive(minimum, _):
            let colSpacing = first.spacing ?? 8
            guard minimum > 0, availableWidth.isFinite, availableWidth > 0 else { return 2 }
            return max(1, Int((availableWidth + colSpacing) / (minimum + colSpacing)))
        case .fixed, .flexible:
            return max(1, columns.count)
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = proposal.width ?? 360
        let colCount = resolvedColumnCount(availableWidth: width)
        let colSpacing = columns.first?.spacing ?? 8
        let cellWidth = max(1, (width - colSpacing * CGFloat(colCount - 1)) / CGFloat(colCount))

        var totalHeight: CGFloat = 0
        var rowHeight: CGFloat = 0
        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(ProposedViewSize(width: cellWidth, height: nil))
            rowHeight = max(rowHeight, size.height)
            let isRowEnd = ((index + 1) % colCount == 0) || (index == subviews.count - 1)
            if isRowEnd {
                totalHeight += rowHeight
                if index != subviews.count - 1 {
                    totalHeight += rowSpacing
                }
                rowHeight = 0
            }
        }
        return CGSize(width: width, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let colCount = resolvedColumnCount(availableWidth: bounds.width)
        let colSpacing = columns.first?.spacing ?? 8
        let cellWidth = max(1, (bounds.width - colSpacing * CGFloat(colCount - 1)) / CGFloat(colCount))

        var y = bounds.minY
        var index = 0
        while index < subviews.count {
            let end = min(index + colCount, subviews.count)
            var rowHeight: CGFloat = 0
            var sizes: [CGSize] = []
            for i in index ..< end {
                let s = subviews[i].sizeThatFits(ProposedViewSize(width: cellWidth, height: nil))
                sizes.append(s)
                rowHeight = max(rowHeight, s.height)
            }
            for offset in 0 ..< (end - index) {
                let x = bounds.minX + CGFloat(offset) * (cellWidth + colSpacing)
                subviews[index + offset].place(
                    at: CGPoint(x: x, y: y),
                    proposal: ProposedViewSize(width: cellWidth, height: rowHeight)
                )
            }
            y += rowHeight + rowSpacing
            index = end
        }
    }
}
