//
//  PlantDef.swift
//  garden
//
//  Plant data definitions with texture mapping from sprite sheet.
//  Replaces PlantType/PlantCatalog for the new rendering engine.
//
//  Sheet layout (farm_plants_growth.png) — 5 cols × 15 rows, 16×16 cells:
//
//  Each ROW is a plant type, each COLUMN is a growth stage (0 = seed → 4 = mature).
//  Corn is 2 rows tall (rows 0–1), all others are 1 row.
//
//  Row 0–1: Corn (2-tall)    Row 6:  Tulip       Row 11: Cabbage
//  Row 2:   Carrot           Row 7:  Lettuce     Row 12: Turnip
//  Row 3:   Cauliflower      Row 8:  Wheat       Row 13: Starfruit
//  Row 4:   Tomato           Row 9:  Pumpkin     Row 14: Cucumber
//  Row 5:   Eggplant         Row 10: Radish
//

import SpriteKit

enum PlantDef: String, CaseIterable {
    // Tier 1
    case corn, carrot, cauliflower, tomato, eggplant
    // Tier 2
    case tulip, lettuce, wheat, pumpkin, radish
    // Tier 3
    case cabbage, turnip, starfruit, cucumber

    /// Growth stage textures sliced from the shared sprite sheet.
    /// Each row is a plant, each column is a growth stage.
    /// Corn is 2 cells tall, so its stages use `region` with height: 2.
    var stages: [SKTexture] {
        let sheet = Self.sheet
        let info = sheetInfo
        let h = spriteHeight
        return (0..<stageCount).map { stage in
            sheet.region(column: info.startCol + stage, row: info.row, width: 1, height: h)
        }
    }

    /// Height in cells (most plants = 1, corn = 2).
    var spriteHeight: Int {
        switch self {
        case .corn: return 2
        default:    return 1
        }
    }

    /// Row and starting column for this plant in the sheet.
    /// Each row is a different plant. Columns are growth stages.
    /// Corn is 2 rows tall so it occupies rows 0–1; subsequent plants shift down.
    private var sheetInfo: (row: Int, startCol: Int) {
        switch self {
        // Tier 1 — corn is 2-tall (rows 0–1), others are 1-tall
        case .corn:        return (0,  0)
        case .carrot:      return (2,  0)
        case .cauliflower: return (3,  0)
        case .tomato:      return (4,  0)
        case .eggplant:    return (5,  0)
        // Tier 2
        case .tulip:       return (6,  0)
        case .lettuce:     return (7,  0)
        case .wheat:       return (8,  0)
        case .pumpkin:     return (9,  0)
        case .radish:      return (10, 0)
        // Tier 3
        case .cabbage:     return (11, 0)
        case .turnip:      return (12, 0)
        case .starfruit:   return (13, 0)
        case .cucumber:    return (14, 0)
        }
    }

    /// Seconds between each growth stage advance.
    var growthInterval: TimeInterval {
        switch self {
        case .corn:        return 20
        case .carrot:      return 15
        case .cauliflower: return 25
        case .tomato:  return 20
        case .eggplant:    return 25
        case .tulip:       return 15
        case .lettuce:     return 15
        case .wheat:       return 20
        case .pumpkin:     return 30
        case .radish:      return 15
        case .cabbage:     return 20
        case .turnip:      return 15
        case .starfruit:   return 30
        case .cucumber:    return 20
        }
    }

    /// Total grow time from seed to harvestable.
    var totalGrowTime: TimeInterval {
        growthInterval * Double(stageCount - 1)
    }

    /// Number of growth stages (corn = 5, all others = 4).
    var stageCount: Int {
        switch self {
        case .corn: return 5
        default:    return 4
        }
    }

    /// Item id added to inventory on harvest.
    var harvestItemId: String { rawValue }

    /// Display name.
    var displayName: String { rawValue.capitalized }

    /// Look up by raw value string.
    static func find(_ id: String) -> PlantDef? {
        PlantDef(rawValue: id)
    }

    // MARK: - Seed & Item Textures (farm_plants_items sheet)

    /// Seed packet texture (column 0 of the items sheet).
    var seedTexture: SKTexture {
        Self.itemsSheet.cell(column: 0, row: itemsRow)
    }

    /// Harvested item texture (column 1 of the items sheet).
    var itemTexture: SKTexture {
        Self.itemsSheet.cell(column: 1, row: itemsRow)
    }

    /// Row index in the items sheet — plants listed left-to-right, tier-by-tier.
    private var itemsRow: Int {
        switch self {
        case .corn:        return 1
        case .carrot:      return 2
        case .cauliflower: return 3
        case .tomato:      return 4
        case .eggplant:    return 5
        case .tulip:       return 6
        case .lettuce:     return 7
        case .wheat:       return 8
        case .pumpkin:     return 9
        case .radish:      return 10
        case .cabbage:     return 11
        case .turnip:      return 12
        case .starfruit:   return 13
        case .cucumber:    return 14
        }
    }

    // Single sheet, loaded once, shared across all cases
    private static let sheet = SpriteSheet(
        imageNamed: "farm_plants_growth",
        cellSize: CGSize(width: 16, height: 16)
    )

    private static let itemsSheet = SpriteSheet(
        imageNamed: "farm_plants_items",
        cellSize: CGSize(width: 16, height: 16)
    )
}
