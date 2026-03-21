//
//  InventorySheet.swift
//  garden
//
//  Inventory display styled with Sprout Lands UI.
//

import SwiftUI
import SpriteKit

struct InventorySheet: View {
    let inventory: [String: Int]
    @Environment(\.dismiss) private var dismiss

    private var sorted: [(key: String, value: Int)] {
        inventory.sorted { $0.key < $1.key }
    }

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Inventory", dismiss: dismiss)

            if inventory.isEmpty {
                Spacer()
                VStack(spacing: 16) {
                    Image("ui_wicon_5_1")
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 56, height: 56)
                    Text("Inventory is empty")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(SLColor.text)
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(sorted, id: \.key) { item in
                            HStack(spacing: 12) {
                                InventoryItemIcon(itemKey: item.key)
                                    .frame(width: 32, height: 32)

                                Text(item.key.replacingOccurrences(of: "_", with: " ").capitalized)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(SLColor.text)

                                Spacer()

                                Text("×\(item.value)")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(SLColor.dark)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(SLColor.fill.opacity(0.5))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(SLColor.medium, lineWidth: 1.5)
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }
            }
        }
    }
}

/// Renders an inventory item icon — tries PlantDef item texture, falls back to asset catalog.
private struct InventoryItemIcon: View {
    let itemKey: String

    var body: some View {
        if let def = PlantDef.find(itemKey) {
            Image(decorative: def.itemTexture.cgImage(), scale: 1.0)
                .interpolation(.none)
                .resizable()
        } else if itemKey.contains("bouquet") {
            Image("gift_present_0")
                .interpolation(.none)
                .resizable()
        } else {
            Image("gift_present_0")
                .interpolation(.none)
                .resizable()
        }
    }
}

#Preview {
    InventorySheet(inventory: ["tomato": 5, "corn": 3])
}
