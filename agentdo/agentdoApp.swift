//
//  agentdoApp.swift
//  agentdo
//
//  Created by Irfan Asif on 12/05/26.
//

import SwiftUI

@main
struct agentdoApp: App {
    var body: some Scene {
        #if os(macOS)
        WindowGroup {
            ContentView()
        }
        .defaultSize(width: 400, height: 460)
        .windowResizability(.contentSize)
        .windowLevel(.floating)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarLabelStyle(fixed: .iconOnly)
        .restorationBehavior(.disabled)

        WindowGroup("AgentDo Settings", id: AppWindowID.settings) {
            SettingsView()
        }
        .defaultSize(width: SettingsMetric.windowWidth, height: SettingsMetric.windowHeight)
        .windowResizability(.contentSize)
        .windowLevel(.floating)
        .windowStyle(.hiddenTitleBar)
        .windowToolbarLabelStyle(fixed: .iconOnly)
        .restorationBehavior(.disabled)
        #else
        WindowGroup {
            ContentView()
        }
        #endif
    }
}
