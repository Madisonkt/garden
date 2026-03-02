//
//  SeedPickerSheet.swift
//  garden
//
//  Seed selection sheet styled with Sprout Lands UI.
//

import SwiftUI

struct SeedPickerSheet: View {
    @Binding var selectedSeedId: String
    @Environment(\.dismiss) private var dismiss

    private let seeds: [(id: String, name: String, sprite: String)] = [
        ("strawberry", "Strawberry", "plant_strawberry_2"),
        ("carrot",     "Carrot",     "plant_carrot_2"),
        ("tulip",      "Tulip",      "plant_tulip_2"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Choose a Seed", dismiss: dismiss)

            VStack(spacing: 8) {
                ForEach(seeds, id: \.id) { seed in
                    Button {
                        selectedSeedId = seed.id
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(seed.sprite)
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 36, height: 36)

                            Text(seed.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(SLColor.text)

                            Spacer()

                            if selectedSeedId == seed.id {
                                Image("ui_special_3_0")
                                    .interpolation(.none)
                                    .resizable()
                                    .frame(width: 20, height: 20)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(selectedSeedId == seed.id ? SLColor.light : SLColor.fill.opacity(0.5))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(SLColor.medium, lineWidth: 1.5)
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)

            Spacer()
        }
    }
}

#Preview {
    SeedPickerSheet(selectedSeedId: .constant("strawberry"))
}
