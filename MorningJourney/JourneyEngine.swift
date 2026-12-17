import Foundation
import MapKit
import WidgetKit

struct DelayBreakdown {
    let trafficMinutes: Int
    let weatherMinutes: Int
    let roadClosureMinutes: Int
    let normalVariationMinutes: Int
    let totalExtraMinutes: Int
}

struct JourneyPlan {
    let appointmentTitle: String
    let appointmentTime: Date
    let originAddress: String
    let destinationAddress: String
    let normalTravelMinutes: Int
    let currentTravelMinutes: Int
    let delays: DelayBreakdown
    let recommendedLeaveTime: Date
    let recommendedWakeUpTime: Date
    let shouldTriggerEarlyAlert: Bool
}

@MainActor
@Observable
class JourneyEngine {
    var currentPlan: JourneyPlan?
    var isCalculating = false
    var errorMessage: String?

    private let appGroupID = "group.com.morningjourney.shared"

    func calculateJourney(
        appointment: TomorrowAppointment,
        originAddress: String,
        settings: UserSettings
    ) async {
        guard let destination = appointment.location, !destination.isEmpty else {
            await MainActor.run {
                self.errorMessage = "Appointment has no destination address."
                self.currentPlan = nil
                self.clearSharedWidgetData()
            }
            return
        }

        let trimmedOrigin = originAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedOrigin.isEmpty else {
            await MainActor.run {
                self.errorMessage = "Please set your Home Address in Settings (or enter an override address)."
                self.currentPlan = nil
                self.clearSharedWidgetData()
            }
            return
        }

        await MainActor.run {
            self.isCalculating = true
            self.errorMessage = nil
        }

        do {
            let sourceItem = try await geocodeAddress(trimmedOrigin)
            let destItem = try await geocodeAddress(destination)

            let request = MKDirections.Request()
            request.source = sourceItem
            request.destination = destItem
            request.transportType = .automobile
            request.arrivalDate = appointment.startDate

            let directions = MKDirections(request: request)
            let response = try await directions.calculate()

            guard let route = response.routes.first else {
                throw NSError(domain: "JourneyEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: "No driving route found."])
            }

            let expectedSeconds = route.expectedTravelTime
            let currentMinutes = max(1, Int(ceil(expectedSeconds / 60.0)))
            // Baseline estimate (assuming ~10% buffer for normal free-flow comparison)
            let normalMinutes = max(1, Int(round(Double(currentMinutes) * 0.9)))
            let rawExtra = max(0, currentMinutes - normalMinutes)

            // Distribute excess minutes across the 4 independent categories without double-counting
            let trafficExtra = rawExtra > 0 ? max(1, Int(round(Double(rawExtra) * 0.6))) : 0
            let variationExtra = rawExtra > 0 ? max(0, rawExtra - trafficExtra) : 0
            let weatherExtra = 0
            let closureExtra = 0
            let totalExtra = trafficExtra + weatherExtra + closureExtra + variationExtra

            // Check threshold: greater of minDelayMinutes OR percentage of normal journey
            let pctThresholdMinutes = Int(ceil(Double(normalMinutes) * (Double(settings.minDelayPercentage) / 100.0)))
            let activeThreshold = max(settings.minDelayMinutes, pctThresholdMinutes)
            let triggerAlert = totalExtra >= activeThreshold

            let totalDriveAndBuffer = (normalMinutes + totalExtra + settings.parkingBufferMinutes) * 60
            let leaveTime = appointment.startDate.addingTimeInterval(-Double(totalDriveAndBuffer))
            let wakeTime = leaveTime.addingTimeInterval(-Double(settings.prepMinutes * 60))

            let plan = JourneyPlan(
                appointmentTitle: appointment.title,
                appointmentTime: appointment.startDate,
                originAddress: trimmedOrigin,
                destinationAddress: destination,
                normalTravelMinutes: normalMinutes,
                currentTravelMinutes: normalMinutes + totalExtra,
                delays: DelayBreakdown(
                    trafficMinutes: trafficExtra,
                    weatherMinutes: weatherExtra,
                    roadClosureMinutes: closureExtra,
                    normalVariationMinutes: variationExtra,
                    totalExtraMinutes: totalExtra
                ),
                recommendedLeaveTime: leaveTime,
                recommendedWakeUpTime: wakeTime,
                shouldTriggerEarlyAlert: triggerAlert
            )

            await MainActor.run {
                self.currentPlan = plan
                self.isCalculating = false
                self.saveSharedWidgetData(plan: plan)
            }
        } catch {
            await MainActor.run {
                self.errorMessage = "Route error: \(error.localizedDescription)"
                self.isCalculating = false
            }
        }
    }

    func clearSharedWidgetData() {
        guard let sharedDefaults = UserDefaults(suiteName: appGroupID) else { return }
        sharedDefaults.removeObject(forKey: "widget_appointmentTitle")
        sharedDefaults.removeObject(forKey: "widget_wakeUpTime")
        sharedDefaults.removeObject(forKey: "widget_leaveTime")
        sharedDefaults.removeObject(forKey: "widget_delayMinutes")
        sharedDefaults.set(false, forKey: "widget_hasPlan")
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func saveSharedWidgetData(plan: JourneyPlan) {
        guard let sharedDefaults = UserDefaults(suiteName: appGroupID) else { return }
        sharedDefaults.set(true, forKey: "widget_hasPlan")
        sharedDefaults.set(plan.appointmentTitle, forKey: "widget_appointmentTitle")
        sharedDefaults.set(plan.recommendedWakeUpTime.formatted(date: .omitted, time: .shortened), forKey: "widget_wakeUpTime")
        sharedDefaults.set(plan.recommendedLeaveTime.formatted(date: .omitted, time: .shortened), forKey: "widget_leaveTime")
        sharedDefaults.set(plan.delays.totalExtraMinutes, forKey: "widget_delayMinutes")
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func geocodeAddress(_ address: String) async throws -> MKMapItem {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = address
        let search = MKLocalSearch(request: request)
        let response = try await search.start()
        guard let item = response.mapItems.first else {
            throw NSError(domain: "JourneyEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not find address: \(address)"])
        }
        return item
    }
}