//
//  InventorySheet.swift
//  garden
//
//  Inventory display styled with Sprout Lands UI.
//

import SwiftUI

struct InventorySheet: View {
    let inventory: [String: Int]
    @Environment(\.dismiss) private var dismiss

    private var sorted: [(key: String, value: Int)] {
        inventory.sorted { $0.key < $1.key }
    }

    private func sprite(for key: String) -> String {
        switch key {
        case let k where k.contains("strawberry"): return "plant_strawberry_2"
        case let k where k.contains("carrot"):     return "plant_carrot_2"
        case let k where k.contains("tulip"):      return "plant_tulip_2"
        case let k where k.contains("bouquet"):    return "gift_present_0"
        default: return "gift_present_0"
        }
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
                                Image(sprite(for: item.key))
                                    .interpolation(.none)
                                    .resizable()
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

#Preview {
    InventorySheet(inventory: ["strawberry_seed": 5, "carrot_seed": 3])
}
