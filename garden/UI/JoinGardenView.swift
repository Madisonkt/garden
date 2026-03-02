//
//  JoinGardenView.swift
//  garden
//
//  User enters an invite code to join an existing garden.
//

import SwiftUI

struct JoinGardenView: View {
    @EnvironmentObject var appStore: AppStore
    @State private var code: String = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Join a Garden")
                .font(.title2.bold())

            Text("Enter the invite code from your partner")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("Invite Code", text: $code)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.characters)
                .padding(.horizontal, 32)

            Button {
                appStore.partnerCode = code.trimmingCharacters(in: .whitespaces)
                appStore.gardenName = "Our Garden"
                appStore.route = .main
            } label: {
                Text("Join")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(code.isEmpty ? Color.gray : Color.green)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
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
    JoinGardenView()
        .environmentObject(AppStore())
}
