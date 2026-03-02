import Foundation

struct PlantType {
    let id: String
    let spriteNames: [String]          // 3 stages
    let stageDurations: [TimeInterval] // seconds per stage, length = 3
    let harvestItemId: String

    var totalGrowTime: TimeInterval {
        stageDurations.reduce(0, +)
    }
}

enum PlantCatalog {
    // Dev times (fast). Later swap to minutes/hours.
    static let strawberry = PlantType(
        id: "strawberry",
        spriteNames: ["plant_strawberry_0", "plant_strawberry_1", "plant_strawberry_2"],
        stageDurations: [10, 20, 30],
        harvestItemId: "strawberry"
    )

    static let carrot = PlantType(
        id: "carrot",
        spriteNames: ["plant_carrot_0", "plant_carrot_1", "plant_carrot_2"],
        stageDurations: [10, 20, 30],
        harvestItemId: "carrot"
    )

    static let tulip = PlantType(
        id: "tulip",
        spriteNames: ["plant_tulip_0", "plant_tulip_1", "plant_tulip_2"],
        stageDurations: [10, 20, 30],
        harvestItemId: "tulip"
    )

    static func type(for id: String) -> PlantType? {
        switch id {
        case strawberry.id: return strawberry
        case carrot.id: return carrot
        case tulip.id: return tulip
        default: return nil
        }
    }
}

func growthStageIndex(plantedAt: Date, now: Date, type: PlantType) -> Int {
    let elapsed = now.timeIntervalSince(plantedAt)
    var accum: TimeInterval = 0

    for (i, d) in type.stageDurations.enumerated() {
        accum += d
        if elapsed < accum { return i }
    }
    return type.spriteNames.count - 1
}

func isMature(plantedAt: Date, now: Date, type: PlantType) -> Bool {
    now.timeIntervalSince(plantedAt) >= type.totalGrowTime
}
