import WidgetKit
import SwiftUI

struct JourneyEntry: TimelineEntry {
    let date: Date
    let appointmentTitle: String
    let wakeUpTime: String
    let leaveTime: String
    let delayMinutes: Int
}

struct JourneyProvider: TimelineProvider {
    func placeholder(in context: Context) -> JourneyEntry {
        JourneyEntry(date: Date(), appointmentTitle: "Doctor's Surgery", wakeUpTime: "07:30", leaveTime: "08:45", delayMinutes: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (JourneyEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<JourneyEntry>) -> Void) {
        let entry = placeholder(in: context)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct MorningJourneyWidgetEntryView: View {
    var entry: JourneyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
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