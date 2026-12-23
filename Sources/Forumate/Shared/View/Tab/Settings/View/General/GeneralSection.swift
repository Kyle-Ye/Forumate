//
//  GeneralSection.swift
//  Forumate
//
//  Created by Kyle on 2023/5/22.
//

import Foundation
import OpenSwiftUI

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
                OSSettingMenuPicker(
                    title: "Default View By Type",
                    options: CommunityDetailState.ViewByType.allCases,
                    selection: $defaultViewByType
                ) { $0.rawValue.capitalized }
            } header: {
                Text("Community Setting")
            }
            Section {
                #if os(iOS) || os(watchOS) || os(macOS) || os(visionOS)
                OSSettingMenuPicker(
                    title: "Navigation Split View Style",
                    options: SplitViewStyleType.allCases,
                    selection: $navigationSplitViewStyle
                ) { $0.rawValue }
                #endif
                OSSettingMenuPicker(
                    title: "Picker Style",
                    options: PickerStyleType.allCases,
                    selection: $pickerStyle
                ) { $0.rawValue }
            } header: {
                Text("System UI Style")
            } footer: {
                #if os(macOS)
                EmptyView()
                #else
                VStack(alignment: .leading) {
                    Text("Navigation Split View Style is used in Tabs")
                    Text("Picker Style is used in Settings tab")
                }
                #endif
            }
            Section {
                #if os(iOS) || os(visionOS)
                OSSettingMenuPicker(
                    title: "Open Link In",
                    options: OpenLinkType.allCases,
                    selection: $openLinkType
                ) { $0.rawValue }
                #endif
                Toggle(isOn: $showRecommendCommunity) {
                    Text("Show Recommend Communities")
                }
                #if os(macOS)
                Toggle(isOn: $showMenuBarExtra) {
                    Text("Show ForumateHelper in Menu Bar")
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
