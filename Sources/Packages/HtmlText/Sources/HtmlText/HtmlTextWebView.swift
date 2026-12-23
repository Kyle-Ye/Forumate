//
//  HtmlTextWebView.swift
//
//
//  Created by Kyle on 2023/6/4.
//

#if os(iOS) || os(visionOS) || os(macOS)
import os.log
import OpenSwiftUI
import WebKit

#if os(iOS) || os(visionOS)
struct HtmlTextWebView: UIViewRepresentable {
    @Binding var dynamicHeight: CGFloat
    let html: String
    let linkTap: ((URL) -> Void)?
    
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        #if DEBUG
        webView.isInspectable = true
        #endif
        webView.scrollView.bounces = false
        webView.navigationDelegate = context.coordinator
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor.clear
        webView.scrollView.backgroundColor = UIColor.clear
        context.coordinator.loadedHTML = html
        DispatchQueue.main.async {
            webView.loadHTMLString(html, baseURL: Bundle.main.bundleURL)
        }
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.loadedHTML != html {
            context.coordinator.loadedHTML = html
            webView.loadHTMLString(html, baseURL: Bundle.main.bundleURL)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    static func dismantleUIView(_ uiView: WKWebView, coordinator _: Coordinator) {
        uiView.navigationDelegate = nil
    }
}

#elseif os(macOS)
struct HtmlTextWebView: NSViewRepresentable {
    @Binding var dynamicHeight: CGFloat
    let html: String
    let linkTap: ((URL) -> Void)?
    
    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        #if DEBUG
        webView.isInspectable = true
        #endif
        webView.navigationDelegate = context.coordinator
        DispatchQueue.main.async {
            webView.loadHTMLString(html, baseURL: Bundle.main.bundleURL)
        }
        return webView
    }
    
    func updateNSView(_: WKWebView, context _: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    static func dismantleNSView(_ uiView: WKWebView, coordinator _: Coordinator) {
        uiView.navigationDelegate = nil
    }
}

#endif

extension HtmlTextWebView {
    class Coordinator: NSObject, WKNavigationDelegate {
        let criticalHeight: CGFloat = 99999
        var parent: HtmlTextWebView
        var loadedHTML: String = ""
        
        let logger = Logger(subsystem: "HtmlTextWebView", category: "Coordinator")
        
        init(_ parent: HtmlTextWebView) {
            self.parent = parent
        }
        
        public func webView(_ webView: WKWebView, didFinish _: WKNavigation!) {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(60))
                let value = try? await webView.evaluateJavaScript(
                    "Math.max(document.body ? document.body.scrollHeight : 0, document.documentElement ? document.documentElement.scrollHeight : 0)"
                )
                let scrollHeight: Double? = (value as? NSNumber)?.doubleValue ?? (value as? Double)
                guard let scrollHeight, scrollHeight > 0, scrollHeight < self.criticalHeight else {
                    return
                }
                let finalHeight = ceil(scrollHeight)
                if abs(self.parent.dynamicHeight - finalHeight) > 1 {
                    self.parent.dynamicHeight = finalHeight
                }
            }
        }
        
        func webView(_: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard navigationAction.navigationType == WKNavigationType.linkActivated,
                  let url = navigationAction.request.url else {
                decisionHandler(WKNavigationActionPolicy.allow)
                return
            }
            parent.linkTap?(url)
            decisionHandler(WKNavigationActionPolicy.cancel)
        }
        
        override var description: String {
            super.description + " Hash" + parent.html.hashValue.description
        }
    }
}
#endif
