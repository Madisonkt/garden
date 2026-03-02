//
//  OnboardingView.swift
//  garden
//
//  First screen – user chooses to create or join a garden.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appStore: AppStore

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Title
            VStack(spacing: 8) {
                Text("🌱")
                    .font(.system(size: 56))
                Text("Couples Garden")
                    .font(.largeTitle.bold())
                Text("Grow something together")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Actions
            VStack(spacing: 14) {
                Button {
                    appStore.route = .createGarden
                } label: {
                    Text("Create a Garden")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button {
                    appStore.route = .joinGarden
                } label: {
                    Text("Join a Garden")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray5))
                        .foregroundStyle(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppStore())
}
