import WidgetKit
import SwiftUI

struct JourneyEntry: TimelineEntry {
    let date: Date
    let hasPlan: Bool
    let appointmentTitle: String
    let wakeUpTime: String
    let leaveTime: String
    let delayMinutes: Int
}

struct JourneyProvider: TimelineProvider {
    private let appGroupID = "group.com.morningjourney.shared"

    func placeholder(in context: Context) -> JourneyEntry {
        JourneyEntry(
            date: Date(),
            hasPlan: true,
            appointmentTitle: "Doctor's Surgery",
            wakeUpTime: "07:30",
            leaveTime: "08:45",
            delayMinutes: 0
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (JourneyEntry) -> Void) {
        completion(loadSharedEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<JourneyEntry>) -> Void) {
        let entry = loadSharedEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadSharedEntry() -> JourneyEntry {
        guard let sharedDefaults = UserDefaults(suiteName: appGroupID),
              sharedDefaults.bool(forKey: "widget_hasPlan") else {
            return JourneyEntry(
                date: Date(),
                hasPlan: false,
                appointmentTitle: "No Plans Tomorrow",
                wakeUpTime: "--:--",
                leaveTime: "--:--",
                delayMinutes: 0
            )
        }

        let title = sharedDefaults.string(forKey: "widget_appointmentTitle") ?? "First Appointment"
        let wake = sharedDefaults.string(forKey: "widget_wakeUpTime") ?? "--:--"
        let leave = sharedDefaults.string(forKey: "widget_leaveTime") ?? "--:--"
        let delay = sharedDefaults.integer(forKey: "widget_delayMinutes")

        return JourneyEntry(
            date: Date(),
            hasPlan: true,
            appointmentTitle: title,
            wakeUpTime: wake,
            leaveTime: leave,
            delayMinutes: delay
        )
    }
}

struct MorningJourneyWidgetEntryView: View {
    var entry: JourneyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if entry.hasPlan {
                Text(entry.appointmentTitle)
                    .font(.headline)
                    .lineLimit(1)

                HStack {
                    VStack(alignment: .leading) {
                        Text("WAKE UP")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(entry.wakeUpTime)
                            .font(.title3.bold())
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("LEAVE BY")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(entry.leaveTime)
                            .font(.title3.bold())
                    }
                }

                Spacer()

                Text(entry.delayMinutes == 0 ? "Journey running on time" : "+\(entry.delayMinutes) min delay detected")
                    .font(.caption)
                    .foregroundStyle(entry.delayMinutes == 0 ? .green : .orange)
            } else {
                Spacer()
                HStack {
                    Image(systemName: "moon.stars.fill")
                        .foregroundStyle(.secondary)
                    Text("No Plans Tomorrow")
                        .font(.headline)
                }
                Text("No wake-up alarm scheduled.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

@main
struct MorningJourneyWidget: Widget {
    let kind: String = "MorningJourneyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: JourneyProvider()) { entry in
            MorningJourneyWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Morning Journey")
        .description("Shows your next morning wake-up and departure times.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}