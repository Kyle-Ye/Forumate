//
//  HtmlText.swift
//
//
//  Created by Yanis Plumit on 05.02.2023.
//

import OpenSwiftUI

#if os(iOS) || os(visionOS) || os(macOS)
public struct HtmlText: View {
    let html: String
    
    @State private var dynamicHeight: CGFloat = 24
    let linkTap: ((URL) -> Void)?
    
    public init(rawHtml: String, linkTap: ((URL) -> Void)?) {
        self.html = rawHtml
        self.linkTap = linkTap
    }
    
    public init(body: String, css: CSS, linkTap: ((URL) -> Void)?) {
        self.init(rawHtml: css.makeHtml(body: body), linkTap: linkTap)
    }
    
    public var body: some View {
        HtmlTextWebView(dynamicHeight: $dynamicHeight, html: html, linkTap: linkTap)
            .frame(maxWidth: .infinity)
            .frame(height: max(dynamicHeight, 24))
    }
}
#else
public typealias HtmlText = AttributedText
#endif
