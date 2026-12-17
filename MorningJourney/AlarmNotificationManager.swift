import AlarmKit
import Foundation
import UserNotifications

nonisolated struct JourneyAlarmMetadata: AlarmMetadata {}

@Observable
class AlarmNotificationManager {
    var alarmStatusMessage = "No morning alarm scheduled yet."
    var scheduledAlarmTime: Date?
    private var activeAlarmID: Alarm.ID?

    func requestPermissions() async {
        // 1. Request Notification permission
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])

        // 2. Request AlarmKit permission
        _ = try? await AlarmManager.shared.requestAuthorization()
    }

    func scheduleWakeUp(for plan: JourneyPlan) async {
        await requestPermissions()

        do {
            // Cancel any previous Morning Journey alarm before setting the updated one
            if let existingID = activeAlarmID {
                try? await AlarmManager.shared.cancel(id: existingID)
                activeAlarmID = nil
            }

            let targetTime = plan.recommendedWakeUpTime
            let schedule = Alarm.Schedule.fixed(targetTime)

            let label = plan.shouldTriggerEarlyAlert
                ? "Early Wake-Up: \(plan.appointmentTitle) (+\(plan.delays.totalExtraMinutes)m delay)"
                : "Morning Journey: \(plan.appointmentTitle)"

            let attributes = AlarmAttributes<JourneyAlarmMetadata>(
                presentation: AlarmPresentation(
                    alert: AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: label))
                ),
                tintColor: .orange
            )

            let configuration = AlarmManager.AlarmConfiguration<JourneyAlarmMetadata>.alarm(
                schedule: schedule,
                attributes: attributes
            )

            let newID = UUID()
            _ = try await AlarmManager.shared.schedule(id: newID, configuration: configuration)

            await MainActor.run {
                self.activeAlarmID = newID
                self.scheduledAlarmTime = targetTime
                let formatted = targetTime.formatted(date: .omitted, time: .shortened)
                self.alarmStatusMessage = plan.shouldTriggerEarlyAlert
                    ? "Early alarm set for \(formatted) (+\(plan.delays.totalExtraMinutes) min delay)."
                    : "Wake-up alarm set for \(formatted)."
            }

            if plan.shouldTriggerEarlyAlert {
                await sendNotification(
                    title: "Earlier Wake-Up Alarm Set",
                    body: "Delay of +\(plan.delays.totalExtraMinutes) min detected for \(plan.appointmentTitle). Alarm set for \(targetTime.formatted(date: .omitted, time: .shortened))."
                )
            }
        } catch {
            await MainActor.run {
                self.alarmStatusMessage = "Alarm error: \(error.localizedDescription)"
            }
        }
    }

    func cancelScheduledAlarmAndNotifyNoPlans() async {
        if let existingID = activeAlarmID {
            try? await AlarmManager.shared.cancel(id: existingID)
            activeAlarmID = nil
        }

        await MainActor.run {
            self.scheduledAlarmTime = nil
            self.alarmStatusMessage = "No appointments tomorrow. No alarm scheduled."
        }

        await sendNotification(
            title: "Tomorrow's Planning Complete",
            body: "No appointments requiring travel were found in your calendar. No wake-up alarm has been scheduled."
        )
    }

    private func sendNotification(title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Deliver immediately
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}