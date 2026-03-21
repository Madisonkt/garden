import Foundation
import SpriteKit
import UIKit

enum GardenRenderer {

    /// Tile types that are transparent overlays drawn on top of grass.
    private static let overlayTiles: Set<BaseTile> = [.bush, .flowerDecor, .stone, .well, .edgeFoliage]

    private static let grassFillVariants = [
        "tile_grass_0", "tile_grass_1", "tile_grass_2",
        "tile_grass_3", "tile_grass_4", "tile_grass_5"
    ]

    /// Pick the correct grass edge / fill texture for a land tile based on water neighbours.
    private static func grassTextureName(index: Int, baseTiles: [BaseTile], cols: Int, rows: Int) -> String {
        let col = index % cols
        let row = index / cols

        func isLand(_ c: Int, _ r: Int) -> Bool {
            guard c >= 0, c < cols, r >= 0, r < rows else { return false }
            return baseTiles[r * cols + c] != .water
        }

        let t = isLand(col, row - 1)
        let r = isLand(col + 1, row)
        let b = isLand(col, row + 1)
        let l = isLand(col - 1, row)

        if t && r && b && l {
            return grassFillVariants[index % grassFillVariants.count]
        }

        if !t && !l { return "grass_edge_tl" }
        if !t && !r { return "grass_edge_tr" }
        if !b && !l { return "grass_edge_bl" }
        if !b && !r { return "grass_edge_br" }

        if !t { return "grass_edge_t" }
        if !r { return "grass_edge_r" }
        if !b { return "grass_edge_b" }
        if !l { return "grass_edge_l" }

        return "tile_grass_0"
    }

    private static let soilFillVariants = [
        "tile_soil_0", "tile_soil_1", "tile_soil_2",
        "tile_soil_3", "tile_soil_4", "tile_soil_5"
    ]

    /// Pick the correct soil edge / fill texture based on neighbouring soil tiles.
    private static func soilTextureName(index: Int, baseTiles: [BaseTile], cols: Int, rows: Int) -> String {
        let col = index % cols
        let row = index / cols

        func isSoil(_ c: Int, _ r: Int) -> Bool {
            guard c >= 0, c < cols, r >= 0, r < rows else { return false }
            return baseTiles[r * cols + c] == .soil
        }

        let t = isSoil(col, row - 1)
        let r = isSoil(col + 1, row)
        let b = isSoil(col, row + 1)
        let l = isSoil(col - 1, row)

        if t && r && b && l {
            return soilFillVariants[index % soilFillVariants.count]
        }

        if !t && !l { return "soil_edge_tl" }
        if !t && !r { return "soil_edge_tr" }
        if !b && !l { return "soil_edge_bl" }
        if !b && !r { return "soil_edge_br" }

        if !t { return "soil_edge_t" }
        if !r { return "soil_edge_r" }
        if !b { return "soil_edge_b" }
        if !l { return "soil_edge_l" }

        return "tile_soil_0"
    }

    /// Maps BaseTile → asset name (mirrors GardenScene.textureName(for:))
    private static func textureName(for tile: BaseTile) -> String {
        switch tile {
        case .water:       return "tile_water_0"
        case .grass:       return "tile_grass_0"
        case .soil:        return "tile_soil_0"
        case .bush:        return "tile_bush_0"
        case .flowerDecor: return "decor_flower_0"
        case .stone:       return "tile_stone_0"
        case .well:        return "tile_well_0"
        case .edgeFoliage: return "decor_edge_0"
        }
    }

    /// Render the garden grid directly via Core Graphics (no SKView needed).
    static func writeSnapshot(
        baseTiles: [BaseTile],
        plantsByIndex: [Int: PlantInstance],
        giftsByIndex: [Int: GiftInstance],
        characterIndex: Int?,
        partnerIndex: Int?,
        hasGift: Bool,
        nextRefreshAt: Date? = nil
    ) {
        let cols = GardenGrid.width
        let rows = GardenGrid.height
        let tile: CGFloat = GardenGrid.tileSize

        // Render at 4× for crisp pixels in widget
        let scaleFactor: CGFloat = 4
        let imgW = tile * CGFloat(cols) * scaleFactor
        let imgH = tile * CGFloat(rows) * scaleFactor

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = 1  // we handle scaling ourselves
        rendererFormat.opaque = true

        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: imgW, height: imgH),
            format: rendererFormat
        )

        let image = renderer.image { ctx in
            let cgCtx = ctx.cgContext

            // Disable interpolation for crisp pixel art
            cgCtx.interpolationQuality = .none

            // Fill background with deep forest green
            UIColor(red: 30/255, green: 65/255, blue: 14/255, alpha: 1).setFill()
            cgCtx.fill(CGRect(x: 0, y: 0, width: imgW, height: imgH))

            for row in 0..<rows {
                for col in 0..<cols {
                    let index = row * cols + col
                    let tileType = baseTiles[index]
                    let rect = CGRect(
                        x: CGFloat(col) * tile * scaleFactor,
                        y: CGFloat(row) * tile * scaleFactor,
                        width: tile * scaleFactor,
                        height: tile * scaleFactor
                    )

                    if tileType == .water {
                        // Forest tile – fill with dark forest green (no sprite needed)
                        let forestColors: [UIColor] = [
                            UIColor(red: 28/255, green: 62/255, blue: 12/255, alpha: 1),
                            UIColor(red: 32/255, green: 70/255, blue: 15/255, alpha: 1),
                            UIColor(red: 25/255, green: 57/255, blue: 11/255, alpha: 1),
                            UIColor(red: 30/255, green: 67/255, blue: 13/255, alpha: 1),
                        ]
                        let fIdx = (col * 3 + row * 7) % forestColors.count
                        forestColors[fIdx].setFill()
                        cgCtx.fill(rect)
                        // Tree canopy overlay for widget snapshot
                        let treeHash = (col * 17 + row * 11 + (col + row) * 3) % 10
                        if treeHash < 7 {
                            UIImage(named: "tile_bush_0")?.draw(in: rect)
                        }
                    } else {
                        // Land tile: grass autotile base
                        let grassName = grassTextureName(index: index, baseTiles: baseTiles, cols: cols, rows: rows)
                        UIImage(named: grassName)?.draw(in: rect)

                        // Content overlay for non-grass tiles
                        if tileType == .soil {
                            let soilName = soilTextureName(index: index, baseTiles: baseTiles, cols: cols, rows: rows)
                            UIImage(named: soilName)?.draw(in: rect)
                        } else if tileType != .grass {
                            let name = textureName(for: tileType)
                            UIImage(named: name)?.draw(in: rect)
                        }
                    }

                    // Draw plant if present
                    if let plant = plantsByIndex[index],
                       let def = PlantDef.find(plant.plantTypeId) {
                        let elapsed = Date().timeIntervalSince(plant.plantedAt)
                        let stage = min(Int(elapsed / def.growthInterval), def.stageCount - 1)
                        let tex = def.stages[stage]
                        let uiImage = UIImage(cgImage: tex.cgImage())
                        uiImage.draw(in: rect)
                    }

                    // Draw gift if present
                    if giftsByIndex[index] != nil {
                        UIImage(named: "gift_present_0")?.draw(in: rect)
                    }
                }
            }

            // Draw character
            if let charIdx = characterIndex, charIdx >= 0, charIdx < cols * rows {
                let charRow = charIdx / cols
                let charCol = charIdx % cols
                let rect = CGRect(
                    x: CGFloat(charCol) * tile * scaleFactor,
                    y: CGFloat(charRow) * tile * scaleFactor,
                    width: tile * scaleFactor,
                    height: tile * scaleFactor
                )
                UIImage(named: "char_idle_0")?.draw(in: rect)
            }

            // Draw partner character
            if let pIdx = partnerIndex, pIdx >= 0, pIdx < cols * rows {
                let pRow = pIdx / cols
                let pCol = pIdx % cols
                let rect = CGRect(
                    x: CGFloat(pCol) * tile * scaleFactor,
                    y: CGFloat(pRow) * tile * scaleFactor,
                    width: tile * scaleFactor,
                    height: tile * scaleFactor
                )
                UIImage(named: "char_partner_0")?.draw(in: rect)
            }
        }

        // Write PNG
        guard let pngData = image.pngData() else {
            print("⚠️ GardenRenderer: Failed to create PNG.")
            return
        }

        do {
            try pngData.write(to: SharedPaths.snapshotURL, options: [.atomic])
        } catch {
            print("❌ GardenRenderer: Failed writing snapshot PNG: \(error)")
        }

        // Write status JSON
        let status = GardenWidgetStatus(
            updatedAt: Date(),
            hasGift: hasGift,
            nextRefreshAt: nextRefreshAt
        )

        do {
            let data = try JSONEncoder().encode(status)
            try data.write(to: SharedPaths.statusURL, options: [.atomic])
        } catch {
            print("❌ GardenRenderer: Failed writing status JSON: \(error)")
        }
    }
}
