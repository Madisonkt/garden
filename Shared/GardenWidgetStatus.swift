import Foundation

struct GardenWidgetStatus: Codable {
    var updatedAt: Date
    var hasGift: Bool
    var nextRefreshAt: Date?
}
