//
//  GeneralSection.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import SwiftUI

struct GeneralSection: View {
    @AppStorage(DefaultViewByTypeSetting.self)
    private var defaultViewByType
    
    #if os(iOS) || os(watchOS) || os(macOS) || os(visionOS)
    @AppStorage(SplitViewStyleTypeSetting.self)
    private var navigationSplitViewStyle
    #endif

    @AppStorage(PickerStyleTypeSetting.self)
    private var pickerStyle

    #if os(iOS) || os(visionOS)
    @AppStorage(OpenLinkTypeSetting.self)
    private var openLinkType
    #endif
    
    @AppStorage(ShowRecommendCommunity.self)
    private var showRecommendCommunity
    
    #if os(macOS)
    @AppStorage(ShowMenuBarExtra.self)
    private var showMenuBarExtra
    #endif

    var body: some View {
        Form {
            Section {
                Picker("Default View", selection: $defaultViewByType) {
                    ForEach(CommunityDetailState.ViewByType.allCases, id: \.self) { type in
                        Text(type.title).tag(type)
                    }
                }
            } header: {
                Text("Community Settings")
            }
            Section {
                #if os(iOS) || os(watchOS) || os(macOS) || os(visionOS)
                Picker("Column Layout", selection: $navigationSplitViewStyle) {
                    ForEach(SplitViewStyleType.allCases, id: \.rawValue) { type in
                        Text(type.displayTitle(for: pickerStyle))
                            .accessibilityLabel(Text(type.title))
                            .tag(type)
                    }
                }
                #endif
                Picker("Picker Style", selection: $pickerStyle) {
                    ForEach(PickerStyleType.allCases, id: \.rawValue) { type in
                        Text(type.displayTitle(for: pickerStyle))
                            .accessibilityLabel(Text(type.title))
                            .tag(type)
                    }
                }
            } header: {
                Text("Interface")
            } footer: {
                #if os(macOS)
                EmptyView()
                #else
                VStack(alignment: .leading) {
                    #if !os(tvOS)
                    Text("The column layout controls how the sidebar and details share the screen.")
                    #endif
                    Text("Picker style changes how options appear in General.")
                }
                #endif
            }
            Section {
                #if os(iOS) || os(visionOS)
                Picker("Open Link In", selection: $openLinkType) {
                    ForEach(OpenLinkType.allCases, id: \.rawValue) { type in
                        Text(type.title).tag(type)
                    }
                }
                #endif
                Toggle(isOn: $showRecommendCommunity) {
                    Text("Show Recommended Communities")
                }
                #if os(macOS)
                Toggle(isOn: $showMenuBarExtra) {
                    Text("Show Forumate Helper in the Menu Bar")
                }
                #endif
            } header: {
                Text("Other")
            }
            #if !os(tvOS)
            .controlSize(.large)
            #endif
        }
        .formStyle(.grouped)
        .pickerStyleType(pickerStyle)
    }
}

#Preview {
    NavigationStack {
        GeneralSection()
            .navigationTitle("General")
        #if os(iOS) || os(visionOS) || os(watchOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
