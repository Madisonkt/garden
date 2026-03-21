//
//  SeedPickerSheet.swift
//  garden
//
//  Seed selection sheet styled with Sprout Lands UI.
//

import SwiftUI
import SpriteKit

struct SeedPickerSheet: View {
    @Binding var selectedSeedId: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Choose a Seed", dismiss: dismiss)

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(PlantDef.allCases, id: \.rawValue) { def in
                        Button {
                            selectedSeedId = def.rawValue
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                // Show seed packet icon
                                SeedSpriteView(texture: def.seedTexture)
                                    .frame(width: 36, height: 36)

                                Text(def.displayName)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(SLColor.text)

                                Spacer()

                                if selectedSeedId == def.rawValue {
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
                                    .fill(selectedSeedId == def.rawValue ? SLColor.light : SLColor.fill.opacity(0.5))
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
            }
        }
    }
}

/// Renders an SKTexture as a SwiftUI Image.
private struct SeedSpriteView: View {
    let texture: SKTexture

    var body: some View {
        Image(decorative: texture.cgImage(), scale: 1.0)
            .interpolation(.none)
            .resizable()
    }
}

#Preview {
    SeedPickerSheet(selectedSeedId: .constant("tomato"))
}
