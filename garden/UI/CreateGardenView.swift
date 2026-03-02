//
//  CreateGardenView.swift
//  garden
//
//  User enters a name for their new garden.
//

import SwiftUI

struct CreateGardenView: View {
    @EnvironmentObject var appStore: AppStore
    @State private var name: String = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Name Your Garden")
                .font(.title2.bold())

            TextField("e.g. Our Little Garden", text: $name)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 32)

            Button {
                appStore.gardenName = name.isEmpty ? "Our Garden" : name
                appStore.generateInviteCode()
                appStore.route = .pairing
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(name.isEmpty ? Color.gray : Color.green)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 32)

            Button("Back") {
                appStore.route = .onboarding
            }
            .foregroundStyle(.secondary)

            Spacer()
        }
    }
}

#Preview {
    CreateGardenView()
        .environmentObject(AppStore())
}
