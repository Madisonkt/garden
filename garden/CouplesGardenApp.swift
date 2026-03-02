//
//  CouplesGardenApp.swift
//  garden
//
//  Created by Madison Tomihiro on 3/1/26.
//

import SwiftUI

@main
struct CouplesGardenApp: App {
    /// Use the shared singleton so SpriteKit and SwiftUI see the same store.
    @StateObject private var store = GardenStore.shared
    @StateObject private var appStore = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(appStore)
        }
    }
}
