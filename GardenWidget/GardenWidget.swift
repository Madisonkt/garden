import WidgetKit
import SwiftUI

struct GardenEntry: TimelineEntry {
    let date: Date
    let image: UIImage?
    let status: GardenWidgetStatus?
}

struct Provider: TimelineProvider {

    func placeholder(in context: Context) -> GardenEntry {
        GardenEntry(date: Date(), image: nil, status: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (GardenEntry) -> Void) {
        completion(loadEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GardenEntry>) -> Void) {
        let entry = loadEntry(date: Date())

        // Refresh strategy:
        // If status contains nextRefreshAt, use it. Otherwise refresh in ~30 minutes.
        let refresh = entry.status?.nextRefreshAt ?? Calendar.current.date(byAdding: .minute, value: 30, to: Date())!

        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }

    private func loadEntry(date: Date) -> GardenEntry {
        let image = UIImage(contentsOfFile: SharedPaths.snapshotURL.path)

        var status: GardenWidgetStatus? = nil
        if let data = try? Data(contentsOf: SharedPaths.statusURL) {
            status = try? JSONDecoder().decode(GardenWidgetStatus.self, from: data)
        }

        return GardenEntry(date: date, image: image, status: status)
    }
}

struct GardenWidgetView: View {
    let entry: Provider.Entry

    var body: some View {
        ZStack {
            if let img = entry.image {
                Image(uiImage: img)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFill()
                    .clipped()
            } else {
                // Fallback placeholder
                Color(red: 0.42, green: 0.68, blue: 0.34) // garden green
                VStack(spacing: 4) {
                    Text("🌱")
                        .font(.system(size: 28))
                    Text("garden")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }

            // Optional overlay: subtle gift badge
            if entry.status?.hasGift == true {
                VStack {
                    HStack {
                        Spacer()
                        Text("🎁")
                            .font(.system(size: 14))
                            .padding(8)
                            .background(.black.opacity(0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .padding(10)
                    }
                    Spacer()
                }
            }
        }
        .containerBackground(Color(red: 0.42, green: 0.68, blue: 0.34), for: .widget)
    }
}

@main
struct GardenWidget: Widget {
    let kind: String = "GardenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            GardenWidgetView(entry: entry)
        }
        .configurationDisplayName("Garden")
        .description("Your shared plot, always growing.")
        .supportedFamilies([.systemMedium]) // rectangle
    }
}
