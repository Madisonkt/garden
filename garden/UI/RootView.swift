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
        ZStack {
            Color(red: 30/255, green: 65/255, blue: 14/255)
                .ignoresSafeArea()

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
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.25), value: appStore.route)
    }
}

#Preview {
    RootView()
        .environmentObject(AppStore())
        .environmentObject(GardenStore.shared)
}
