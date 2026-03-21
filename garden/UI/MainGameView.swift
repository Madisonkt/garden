//
//  MainGameView.swift
//  garden
//
//  Main game shell wrapping the SpriteKit GardenScene with a top bar and bottom action bar.
//  Styled with Sprout Lands UI Pack sprites.
//

import SwiftUI
import SpriteKit

struct MainGameView: View {
    @EnvironmentObject var appStore: AppStore
    @EnvironmentObject var gardenStore: GardenStore

    // MARK: - Sheet State

    @State private var showSeeds = false
    @State private var showGifts = false
    @State private var showTasks = false
    @State private var showInventory = false
    @State private var showCustomize = false
    @State private var showPlantInfo = false
    @State private var showDebugAtlas = false
    @State private var inspectedPlantTypeId: String = ""
    @State private var inspectedPlantedAt: Date = .distantPast

    // MARK: - Toast State

    @State private var toastMessage: String?
    @State private var showToast = false

    // MARK: - Scene

    @State private var scene: GardenScene = {
        let s = GardenScene(size: CGSize(width: 320, height: 480))
        s.scaleMode = .resizeFill
        s.store = .shared
        return s
    }()

    var body: some View {
        ZStack {
            // MARK: Garden Scene – full-bleed behind safe area
            SpriteView(scene: scene)
                .ignoresSafeArea()

            // MARK: UI Overlay – within safe area
            VStack(spacing: 0) {
                // MARK: Top Bar
                HStack(spacing: 6) {
                    PixelPanel {
                        PixelTopBar(
                            gardenName: appStore.gardenName,
                            isPaired: appStore.isPaired
                        ) {
                            // future: settings
                        }
                    }

                    // Debug atlas viewer
                    Button { showDebugAtlas = true } label: {
                        Image(systemName: "ladybug")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(SLColor.text)
                            .frame(width: 36, height: 36)
                            .background(SLColor.fill)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(SLColor.dark, lineWidth: 2))
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)

                Spacer()

                // MARK: Bottom Action Bar
                bottomBar
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
            }

            // MARK: - Toast Overlay
            if showToast, let msg = toastMessage {
                VStack {
                    Spacer()

                    PixelPanel {
                        HStack(spacing: 8) {
                            Image("gift_present_0")
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 24, height: 24)
                            Text(msg)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(SLColor.text)
                                .lineLimit(2)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 100)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .allowsHitTesting(false)
            }
        }
        .onChange(of: appStore.selectedSeedId) { _, newValue in
            scene.setSelectedSeed(id: newValue)
        }
        .onAppear {
            // Wire scene to AppStore
            scene.appStore = appStore
            scene.setSelectedSeed(id: appStore.selectedSeedId)

            // Gift claim callback → show toast
            scene.onGiftClaimed = { gift in
                let msg: String
                if let note = gift.message, !note.isEmpty {
                    msg = "\(note)"
                } else {
                    msg = "You received a bouquet! 💐"
                }
                showToastMessage(msg)
            }

            // Growing plant tapped → show info sheet
            scene.onPlantTapped = { typeId, plantedAt in
                inspectedPlantTypeId = typeId
                inspectedPlantedAt = plantedAt
                showPlantInfo = true
            }

            // Harvest callback → show toast
            scene.onHarvestedItem = { itemId, count in
                showToastMessage("Harvested \(itemId.capitalized)!")
            }
        }
        // MARK: Sheets
        .sheet(isPresented: $showSeeds) {
            SeedPickerSheet(selectedSeedId: $appStore.selectedSeedId)
                .presentationDetents([.medium])
                .pixelSheetBackground()
        }
        .sheet(isPresented: $showGifts) {
            GiftsSheet(onBouquetSent: { gift in
                // Spawn the gift in the scene
                scene.spawnGift(gift)
                showToastMessage("Bouquet sent! 💐")
            })
            .presentationDetents([.medium])
            .pixelSheetBackground()
        }
        .sheet(isPresented: $showTasks) {
            TasksSheet()
                .presentationDetents([.medium])
                .pixelSheetBackground()
        }
        .sheet(isPresented: $showInventory) {
            InventorySheet(inventory: appStore.inventory)
                .presentationDetents([.medium])
                .pixelSheetBackground()
        }
        .sheet(isPresented: $showCustomize) {
            CustomizeSheet()
                .presentationDetents([.medium])
                .pixelSheetBackground()
        }
        .sheet(isPresented: $showPlantInfo) {
            PlantInfoSheet(plantTypeId: inspectedPlantTypeId, plantedAt: inspectedPlantedAt)
                .presentationDetents([.medium])
                .pixelSheetBackground()
        }
        .sheet(isPresented: $showDebugAtlas) {
            DebugAtlasSheet()
                .presentationDetents([.large])
                .pixelSheetBackground()
        }
    }

    // MARK: - Toast

    private func showToastMessage(_ message: String) {
        toastMessage = message
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showToast = true
        }
        // Auto-dismiss after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation(.easeOut(duration: 0.25)) {
                showToast = false
            }
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        PixelPanel {
            HStack(spacing: 0) {
                PixelButton(iconName: "ui_wicon_1_0", label: "Seeds")  { showSeeds = true }
                PixelButton(iconName: "ui_special_3_0", label: "Gifts") { showGifts = true }
                PixelButton(iconName: "ui_wicon_3_1", label: "Tasks")  { showTasks = true }
                PixelButton(iconName: "ui_wicon_5_1", label: "Items")  { showInventory = true }
                PixelButton(iconName: "ui_wicon_3_2", label: "Style")  { showCustomize = true }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
        }
    }
}

#Preview {
    MainGameView()
        .environmentObject(AppStore())
        .environmentObject(GardenStore.shared)
}
