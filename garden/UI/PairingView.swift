//
//  PairingView.swift
//  garden
//
//  Shows the generated invite code and lets the user enter their partner's code.
//

import SwiftUI

struct PairingView: View {
    @EnvironmentObject var appStore: AppStore
    @State private var partnerInput: String = ""

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Text("Pair With Your Partner")
                .font(.title2.bold())

            // Invite code display
            VStack(spacing: 8) {
                Text("Your Invite Code")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(appStore.inviteCode)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .kerning(6)

                Button {
                    UIPasteboard.general.string = appStore.inviteCode
                } label: {
                    Label("Copy Code", systemImage: "doc.on.doc")
                        .font(.subheadline)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 32)

            // Partner code input
            VStack(spacing: 8) {
                Text("Partner's Code (optional)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextField("Enter their code", text: $partnerInput)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.characters)
                    .padding(.horizontal, 32)
            }

            // Done
            Button {
                if !partnerInput.trimmingCharacters(in: .whitespaces).isEmpty {
                    appStore.partnerCode = partnerInput.trimmingCharacters(in: .whitespaces)
                }
                appStore.route = .main
            } label: {
                Text("Enter Garden")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 32)

            Button("Back") {
                appStore.route = .createGarden
            }
            .foregroundStyle(.secondary)

            Spacer()
        }
    }
}

#Preview {
    let store = AppStore()
    store.inviteCode = "X7K9M2"
    return PairingView().environmentObject(store)
}
