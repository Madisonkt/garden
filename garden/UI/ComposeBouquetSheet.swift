//
//  ComposeBouquetSheet.swift
//  garden
//
//  Compose and send a bouquet with an optional note and wrapping style.
//

import SwiftUI

struct ComposeBouquetSheet: View {
    @EnvironmentObject var appStore: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var note: String = ""
    @State private var selectedWrapping: String = GiftCatalog.defaultWrappingStyle
    @State private var isSending = false

    /// Callback when the bouquet is successfully sent.
    var onSent: ((GiftInstance) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Send Bouquet", dismiss: dismiss)

            ScrollView {
                VStack(spacing: 20) {
                    // Preview
                    Image("gift_present_0")
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .padding(.top, 8)

                    // Cost display
                    HStack(spacing: 6) {
                        Image("plant_tulip_2")
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 20, height: 20)

                        Text("Cost: \(GiftCatalog.bouquetCostTulips) tulips")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(SLColor.text)

                        Spacer()

                        Text("You have: \(appStore.tulipCount)")
                            .font(.system(size: 13))
                            .foregroundStyle(appStore.canSendBouquet ? SLColor.textLight : .red.opacity(0.7))
                    }
                    .padding(.horizontal, 16)

                    // Wrapping style picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Wrapping")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(SLColor.textLight)
                            .padding(.horizontal, 16)

                        HStack(spacing: 12) {
                            ForEach(GiftCatalog.wrappingStyles, id: \.id) { style in
                                Button {
                                    selectedWrapping = style.id
                                } label: {
                                    VStack(spacing: 4) {
                                        Image(style.iconName)
                                            .interpolation(.none)
                                            .resizable()
                                            .frame(width: 32, height: 32)

                                        Text(style.label)
                                            .font(.system(size: 11))
                                            .foregroundStyle(SLColor.text)
                                    }
                                    .padding(8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(selectedWrapping == style.id
                                                  ? SLColor.light
                                                  : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(
                                                selectedWrapping == style.id
                                                    ? SLColor.dark
                                                    : SLColor.medium.opacity(0.3),
                                                lineWidth: 2
                                            )
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Note field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Add a note (optional)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(SLColor.textLight)

                        TextField("Say something sweet...", text: $note)
                            .font(.system(size: 14))
                            .foregroundStyle(SLColor.text)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(SLColor.light)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(SLColor.medium, lineWidth: 1)
                            )
                    }
                    .padding(.horizontal, 16)

                    // Send button
                    Button {
                        sendBouquet()
                    } label: {
                        HStack {
                            Image("ui_icon_1_1")
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 16, height: 16)
                            Text(isSending ? "Sending..." : "Send Bouquet 💐")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            appStore.canSendBouquet && !isSending
                                ? SLColor.dark.cornerRadius(8)
                                : SLColor.medium.opacity(0.5).cornerRadius(8)
                        )
                    }
                    .disabled(!appStore.canSendBouquet || isSending)
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 24)
            }
        }
    }

    private func sendBouquet() {
        isSending = true

        // Deduct tulips & create gift via AppStore
        let message = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let gift = appStore.sendBouquet(
            message: message.isEmpty ? nil : message,
            wrappingStyle: selectedWrapping
        ) else {
            isSending = false
            return
        }

        // For MVP local play, immediately "receive" the gift as partner
        var received = gift
        received.fromUserId = "partner" // simulate partner
        appStore.receiveGift(received)

        // Fire callback so MainGameView can spawn it in the scene
        onSent?(received)

        // Dismiss after short delay for feedback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            dismiss()
        }
    }
}

#Preview {
    ComposeBouquetSheet()
        .environmentObject(AppStore())
}
