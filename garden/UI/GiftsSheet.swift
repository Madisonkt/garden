//
//  GiftsSheet.swift
//  garden
//
//  Gifts screen with Send / Inbox tabs, styled with Sprout Lands UI.
//

import SwiftUI

struct GiftsSheet: View {
    @EnvironmentObject var appStore: AppStore
    @Environment(\.dismiss) private var dismiss

    /// Which tab is active.
    @State private var selectedTab: GiftTab = .send

    /// Show the compose bouquet sheet.
    @State private var showCompose = false

    /// Callback fired when a bouquet is sent (passes the gift to spawn in scene).
    var onBouquetSent: ((GiftInstance) -> Void)?

    enum GiftTab: String, CaseIterable {
        case send  = "Send"
        case inbox = "Inbox"
    }

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Gifts", dismiss: dismiss)

            // Tab picker
            HStack(spacing: 0) {
                ForEach(GiftTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) { selectedTab = tab }
                    } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(selectedTab == tab ? SLColor.text : SLColor.textLight)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                selectedTab == tab
                                    ? SLColor.light.cornerRadius(4)
                                    : Color.clear.cornerRadius(4)
                            )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            // Tab content
            switch selectedTab {
            case .send:  sendTab
            case .inbox: inboxTab
            }

            Spacer(minLength: 0)
        }
        .sheet(isPresented: $showCompose) {
            ComposeBouquetSheet { gift in
                onBouquetSent?(gift)
            }
            .environmentObject(appStore)
            .presentationDetents([.medium])
            .pixelSheetBackground()
        }
    }

    // MARK: - Send Tab

    private var sendTab: some View {
        VStack(spacing: 16) {
            // Bouquet card
            PixelPanel {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Image("gift_present_0")
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Tulip Bouquet")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(SLColor.text)

                            HStack(spacing: 4) {
                                Image("plant_tulip_2")
                                    .interpolation(.none)
                                    .resizable()
                                    .frame(width: 16, height: 16)
                                Text("\(GiftCatalog.bouquetCostTulips) tulips")
                                    .font(.system(size: 13))
                                    .foregroundStyle(SLColor.textLight)
                            }
                        }

                        Spacer()

                        Text("×\(appStore.tulipCount)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(appStore.canSendBouquet ? SLColor.text : .red.opacity(0.7))
                    }

                    Button {
                        showCompose = true
                    } label: {
                        HStack {
                            Image("ui_icon_1_1")
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 16, height: 16)
                            Text("Send Bouquet")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            appStore.canSendBouquet
                                ? SLColor.dark.cornerRadius(6)
                                : SLColor.medium.opacity(0.5).cornerRadius(6)
                        )
                    }
                    .disabled(!appStore.canSendBouquet)
                }
                .padding(14)
            }
            .padding(.horizontal, 16)

            if !appStore.canSendBouquet {
                Text("Harvest \(GiftCatalog.bouquetCostTulips) tulips to send a bouquet!")
                    .font(.system(size: 12))
                    .foregroundStyle(SLColor.textLight)
                    .multilineTextAlignment(.center)
            }

            // Sent gifts history
            if !appStore.sentGifts.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Sent")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(SLColor.textLight)
                        .padding(.horizontal, 16)

                    ForEach(appStore.sentGifts.reversed(), id: \.giftId) { gift in
                        sentGiftRow(gift)
                    }
                }
            }
        }
        .padding(.top, 8)
    }

    private func sentGiftRow(_ gift: GiftInstance) -> some View {
        HStack(spacing: 10) {
            Image("gift_present_0")
                .interpolation(.none)
                .resizable()
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Bouquet")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SLColor.text)
                if let msg = gift.message, !msg.isEmpty {
                    Text(msg)
                        .font(.system(size: 11))
                        .foregroundStyle(SLColor.textLight)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(gift.createdAt, style: .relative)
                .font(.system(size: 11))
                .foregroundStyle(SLColor.textLight)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    // MARK: - Inbox Tab

    private var inboxTab: some View {
        Group {
            if appStore.giftsInbox.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    Image("gift_present_0")
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 56, height: 56)
                        .opacity(0.5)

                    Text("No gifts yet")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(SLColor.text)

                    Text("Gifts from your partner\nwill appear here.")
                        .font(.system(size: 13))
                        .foregroundStyle(SLColor.textLight)
                        .multilineTextAlignment(.center)
                    Spacer()
                }
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(appStore.giftsInbox, id: \.giftId) { gift in
                            inboxGiftRow(gift)
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
    }

    private func inboxGiftRow(_ gift: GiftInstance) -> some View {
        HStack(spacing: 10) {
            Image("gift_present_0")
                .interpolation(.none)
                .resizable()
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Bouquet from partner")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SLColor.text)
                if let msg = gift.message, !msg.isEmpty {
                    Text("\"\(msg)\"")
                        .font(.system(size: 11))
                        .foregroundStyle(SLColor.textLight)
                        .lineLimit(2)
                }
            }

            Spacer()

            if gift.claimedAt != nil {
                Text("Claimed")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.green.opacity(0.7))
            } else {
                Text("Tap in garden")
                    .font(.system(size: 11))
                    .foregroundStyle(SLColor.textLight)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

#Preview {
    GiftsSheet()
        .environmentObject(AppStore())
}
