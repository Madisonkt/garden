//
//  PlantInfoSheet.swift
//  garden
//
//  Shows growth progress for a planted crop.
//

import SwiftUI
import SpriteKit
import Combine

struct PlantInfoSheet: View {
    let plantTypeId: String
    let plantedAt: Date
    @Environment(\.dismiss) private var dismiss

    // Refresh every second so the progress bar animates
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var plantDef: PlantDef? {
        PlantDef.find(plantTypeId)
    }

    var body: some View {
        VStack(spacing: 0) {
            PixelSheetHeader(title: "Growing", dismiss: dismiss)

            if let def = plantDef {
                VStack(spacing: 16) {
                    // Plant icon — show current stage sprite from sheet
                    let elapsed = now.timeIntervalSince(plantedAt)
                    let stagesElapsed = Int(elapsed / def.growthInterval)
                    let stage = min(stagesElapsed, def.stageCount - 1)
                    let tex = def.stages[stage]

                    // Render SKTexture as a SwiftUI Image
                    SpriteTextureView(texture: tex)
                        .frame(width: 64, height: 64)

                    Text(def.displayName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(SLColor.text)

                    // Progress bar
                    let progress = min(elapsed / def.totalGrowTime, 1.0)

                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(SLColor.dark.opacity(0.2))

                                RoundedRectangle(cornerRadius: 4)
                                    .fill(progress >= 1.0
                                          ? Color.green
                                          : Color.orange)
                                    .frame(width: geo.size.width * progress)
                                    .animation(.linear(duration: 1), value: progress)
                            }
                        }
                        .frame(height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(SLColor.medium, lineWidth: 1.5)
                        )

                        // Time remaining label
                        if progress >= 1.0 {
                            Text("Ready to harvest!")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.green)
                        } else {
                            let remaining = def.totalGrowTime - elapsed
                            Text("\(timeString(remaining)) remaining")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(SLColor.textLight)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
            }

            Spacer()
        }
        .onReceive(timer) { self.now = $0 }
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let seconds = Int(max(interval, 0))
        if seconds >= 60 {
            let m = seconds / 60
            let s = seconds % 60
            return "\(m)m \(s)s"
        }
        return "\(seconds)s"
    }
}

// MARK: - SKTexture → SwiftUI bridge

/// Renders an SKTexture as a SwiftUI Image using CGImage extraction.
private struct SpriteTextureView: View {
    let texture: SKTexture

    var body: some View {
        Image(decorative: texture.cgImage(), scale: 1.0)
            .interpolation(.none)
            .resizable()
    }
}

#Preview {
    PlantInfoSheet(plantTypeId: "tomato", plantedAt: Date().addingTimeInterval(-15))
}
