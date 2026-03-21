//
//  DebugAtlasSheet.swift
//  garden
//
//  Debug viewer showing all loaded sprite sheet textures grouped by plant.
//

import SwiftUI
import SpriteKit

struct DebugAtlasSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Debug Atlas", dismiss: dismiss)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(PlantDef.allCases, id: \.rawValue) { def in
                        VStack(alignment: .leading, spacing: 6) {
                            // Plant name + metadata
                            HStack(spacing: 8) {
                                Text(def.displayName)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(SLColor.text)
                                Text("\(def.stageCount) stages · \(def.spriteHeight)h")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(SLColor.textLight)
                            }

                            // Growth stages
                            HStack(spacing: 4) {
                                ForEach(0..<def.stages.count, id: \.self) { i in
                                    VStack(spacing: 2) {
                                        Image(decorative: def.stages[i].cgImage(), scale: 1.0)
                                            .interpolation(.none)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(
                                                width: 32,
                                                height: 32 * CGFloat(def.spriteHeight)
                                            )
                                            .background(SLColor.dark.opacity(0.1))
                                            .clipShape(RoundedRectangle(cornerRadius: 3))

                                        Text("\(i)")
                                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                                            .foregroundStyle(SLColor.textLight)
                                    }
                                }

                                Spacer()

                                // Seed & item textures
                                VStack(spacing: 2) {
                                    Image(decorative: def.seedTexture.cgImage(), scale: 1.0)
                                        .interpolation(.none)
                                        .resizable()
                                        .frame(width: 32, height: 32)
                                        .background(Color.blue.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                    Text("seed")
                                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                                        .foregroundStyle(SLColor.textLight)
                                }

                                VStack(spacing: 2) {
                                    Image(decorative: def.itemTexture.cgImage(), scale: 1.0)
                                        .interpolation(.none)
                                        .resizable()
                                        .frame(width: 32, height: 32)
                                        .background(Color.green.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                    Text("item")
                                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                                        .foregroundStyle(SLColor.textLight)
                                }
                            }
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(SLColor.light)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(SLColor.medium, lineWidth: 1.5)
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
    }
}

#Preview {
    DebugAtlasSheet()
}
