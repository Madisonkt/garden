import Foundation

enum SharedPaths {
    // ✅ CHANGE THIS to your actual app group id
    static let appGroupId = "group.com.madison.garden"

    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
            return url
        }
        // Fallback to Documents when App Group is unavailable (e.g. simulator without provisioning)
        print("⚠️ SharedPaths: App Group container not found, falling back to Documents.")
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    static var snapshotURL: URL {
        containerURL.appendingPathComponent("garden_snapshot.png")
    }

    static var statusURL: URL {
        containerURL.appendingPathComponent("garden_status.json")
    }
}
