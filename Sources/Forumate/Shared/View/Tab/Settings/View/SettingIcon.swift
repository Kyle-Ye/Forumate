//
//  SettingIcon.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import SwiftUI

struct SettingIcon<S: ShapeStyle>: View {
    let icon: String
    let style: S
    
    var body: some View {
        Image(systemName: icon)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .foregroundStyle(.white)
            #if os(iOS)
            .symbolRenderingMode(.monochrome)
            .frame(width: 18, height: 18)
            .frame(width: 28, height: 28)
            .background(style, in: .rect(cornerRadius: 7))
            #else
            .frame(width: 15, height: 15)
            .padding(5)
            .background(style, in: RoundedRectangle(cornerRadius: 5))
            #endif
    }
}

#Preview {
    SettingIcon(icon: "gear", style: .gray)
}
