import EventKit
import Foundation

struct TomorrowAppointment: Identifiable {
    let id: String
    let title: String
    let startDate: Date
    let location: String?
}

@MainActor
@Observable
class CalendarManager {
    private let store = EKEventStore()
    var permissionGranted = false
    var statusMessage = "Tap 'Prepare Tomorrow Now' to check your calendar."
    var firstAppointment: TomorrowAppointment?

    func requestAccessAndFetchTomorrow() async {
        do {
            let granted = try await store.requestFullAccessToEvents()
            await MainActor.run {
                self.permissionGranted = granted
                if granted {
                    self.findFirstAppointmentTomorrow()
                } else {
                    self.statusMessage = "Calendar access denied. Enable it in iPhone Settings."
                }
            }
        } catch {
            await MainActor.run {
                self.statusMessage = "Calendar error: \(error.localizedDescription)"
            }
        }
    }

    func findFirstAppointmentTomorrow() {
        let calendar = Calendar.current
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()) else { return }
        let startOfTomorrow = calendar.startOfDay(for: tomorrow)
        guard let endOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfTomorrow) else { return }

        let predicate = store.predicateForEvents(withStart: startOfTomorrow, end: endOfTomorrow, calendars: nil)
        let events = store.events(matching: predicate)
            .filter { !$0.isAllDay }
            .sorted { $0.startDate < $1.startDate }

        guard let first = events.first else {
            self.firstAppointment = nil
            self.statusMessage = "Tomorrow's planning complete: No appointments found. No wake-up alarm scheduled."
            return
        }

        let cleanLocation = first.location?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.firstAppointment = TomorrowAppointment(
            id: first.eventIdentifier,
            title: first.title ?? "Untitled Event",
            startDate: first.startDate,
            location: (cleanLocation?.isEmpty == false) ? cleanLocation : nil
        )

        if self.firstAppointment?.location == nil {
            self.statusMessage = "Found '\(first.title ?? "Event")', but it has no address. Please add a destination."
        } else {
            self.statusMessage = "Found tomorrow's first appointment."
        }
    }
}