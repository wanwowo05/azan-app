import WidgetKit
import SwiftUI

private let appGroupId = "group.com.imanminimal.azanapp"

struct AzanWidgetEntry: TimelineEntry {
    let date: Date
    let locationLabel: String
    let hijriDate: String
    let nextPrayerName: String
    let nextPrayerTime: String
    let fajrTime: String
    let dhuhrTime: String
    let asrTime: String
    let maghribTime: String
    let ishaTime: String
    let headerColor: Color
    let bodyColor: Color
    let headerForeground: Color
    let bodyForeground: Color
    let accentColor: Color
    let isTransparent: Bool
}

struct AzanProvider: TimelineProvider {
    func placeholder(in context: Context) -> AzanWidgetEntry {
        readEntry()
    }

    func getSnapshot(in context: Context, completion: @escaping (AzanWidgetEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AzanWidgetEntry>) -> Void) {
        let entry = readEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func readEntry() -> AzanWidgetEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        let isTransparent = defaults?.bool(forKey: "is_transparent") ?? false
        let headerHex = isTransparent
            ? (defaults?.string(forKey: "effective_header_argb_hex") ?? "#CC0F4C3A")
            : (defaults?.string(forKey: "header_color_hex") ?? "#FF0F4C3A")
        let bodyHex = isTransparent
            ? (defaults?.string(forKey: "effective_body_argb_hex") ?? "#99FFFFFF")
            : (defaults?.string(forKey: "body_color_hex") ?? "#FFFFFFFF")

        return AzanWidgetEntry(
            date: Date(),
            locationLabel: defaults?.string(forKey: "location_label") ?? "Kuala Lumpur",
            hijriDate: defaults?.string(forKey: "hijri_date") ?? "4 Rajab 1448",
            nextPrayerName: defaults?.string(forKey: "next_prayer_name") ?? "Dhuhr",
            nextPrayerTime: defaults?.string(forKey: "next_prayer_time") ?? "13:14",
            fajrTime: defaults?.string(forKey: "fajr_time") ?? "05:51",
            dhuhrTime: defaults?.string(forKey: "dhuhr_time") ?? "13:14",
            asrTime: defaults?.string(forKey: "asr_time") ?? "16:36",
            maghribTime: defaults?.string(forKey: "maghrib_time") ?? "19:16",
            ishaTime: defaults?.string(forKey: "isha_time") ?? "20:30",
            headerColor: Color(argbHex: headerHex) ?? Color(red: 0.06, green: 0.30, blue: 0.23),
            bodyColor: Color(argbHex: bodyHex) ?? .white,
            headerForeground: Color(argbHex: defaults?.string(forKey: "header_fg_hex") ?? "#FFFFFFFF") ?? .white,
            bodyForeground: Color(argbHex: defaults?.string(forKey: "body_fg_hex") ?? "#FF18221E") ?? .primary,
            accentColor: Color(argbHex: defaults?.string(forKey: "accent_color_hex") ?? "#FF0F4C3A") ?? .green,
            isTransparent: isTransparent
        )
    }
}

struct AzanWidgetEntryView: View {
    var entry: AzanProvider.Entry

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.locationLabel)
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text(entry.hijriDate)
                        .font(.caption2)
                        .opacity(0.85)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Next: \(entry.nextPrayerName)")
                        .font(.caption2)
                        .opacity(0.85)
                    Text(entry.nextPrayerTime)
                        .font(.headline.monospacedDigit())
                }
            }
            .foregroundColor(entry.headerForeground)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(entry.headerColor)

            HStack {
                prayerColumn(name: "Fajr", time: entry.fajrTime)
                prayerColumn(name: "Dhuhr", time: entry.dhuhrTime)
                prayerColumn(name: "Asr", time: entry.asrTime)
                prayerColumn(name: "Maghrib", time: entry.maghribTime)
                prayerColumn(name: "Isha", time: entry.ishaTime)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(entry.bodyColor)
        }
        .containerBackground(for: .widget) {
            entry.isTransparent ? Color.clear : entry.bodyColor
        }
    }

    @ViewBuilder
    private func prayerColumn(name: String, time: String) -> some View {
        let isNext = name.caseInsensitiveCompare(entry.nextPrayerName) == .orderedSame
        VStack(spacing: 3) {
            Text(name)
                .font(.caption2)
                .foregroundColor(isNext ? entry.accentColor : entry.bodyForeground.opacity(0.75))
            Text(time)
                .font(.caption.monospacedDigit().weight(isNext ? .bold : .medium))
                .foregroundColor(isNext ? entry.accentColor : entry.bodyForeground)
        }
        .frame(maxWidth: .infinity)
    }
}

@main
struct AzanWidget: Widget {
    let kind: String = "AzanWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AzanProvider()) { entry in
            AzanWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Azan Prayer Times")
        .description("Glanceable offline prayer schedule synced with your app theme.")
        .supportedFamilies([.systemMedium])
    }
}

private extension Color {
    init?(argbHex: String) {
        let cleaned = argbHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&value) else { return nil }
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF)
        case 8:
            (a, r, g, b) = ((value >> 24) & 0xFF, (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF)
        default:
            return nil
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}
