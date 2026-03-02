//
//  GiftCatalog.swift
//  garden
//
//  Gift definitions and costs for the MVP gifting system.
//

import Foundation

enum GiftCatalog {

    // MARK: - Bouquet

    /// Number of harvested tulips required to craft one bouquet.
    static let bouquetCostTulips = 3

    /// Available wrapping style colour keys.
    static let wrappingStyles: [(id: String, label: String, iconName: String)] = [
        ("pink",  "Pink",  "ui_emoji_2_0"),
        ("blue",  "Blue",  "ui_emoji_1_0"),
        ("green", "Green", "ui_emoji_0_0"),
    ]

    /// Default wrapping style when none is selected.
    static let defaultWrappingStyle = "pink"

    /// Reward item id added to inventory when a bouquet is claimed.
    static let bouquetRewardItemId = "bouquet"

    /// Number of reward items granted when claiming a bouquet.
    static let bouquetRewardCount = 1
}
