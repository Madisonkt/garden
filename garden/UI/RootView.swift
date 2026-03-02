//
//  RootView.swift
//  garden
//
//  Top-level view that switches screens based on AppStore.route.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var appStore: AppStore
    @EnvironmentObject var gardenStore: GardenStore

    var body: some View {
        Group {
            switch appStore.route {
            case .onboarding:
                OnboardingView()
            case .createGarden:
                CreateGardenView()
            case .joinGarden:
                JoinGardenView()
            case .pairing:
                PairingView()
            case .main:
                MainGameView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: appStore.route)
        .background(Color(red: 156/255, green: 213/255, blue: 194/255))
        .ignoresSafeArea()
    }
}

#Preview {
    RootView()
        .environmentObject(AppStore())
        .environmentObject(GardenStore.shared)
}
