import Foundation
import SwiftUI

enum NavigationApp: String, CaseIterable, Identifiable {
    case appleMaps = "Apple Maps"
    case googleMaps = "Google Maps"
    case waze = "Waze"
    var id: String { rawValue }
}

@Observable
class UserSettings {
    var homeAddress: String {
        didSet { UserDefaults.standard.set(homeAddress, forKey: "homeAddress") }
    }
    var prepMinutes: Int {
        didSet { UserDefaults.standard.set(prepMinutes, forKey: "prepMinutes") }
    }
    var parkingBufferMinutes: Int {
        didSet { UserDefaults.standard.set(parkingBufferMinutes, forKey: "parkingBufferMinutes") }
    }
    var preferredNavApp: NavigationApp {
        didSet { UserDefaults.standard.set(preferredNavApp.rawValue, forKey: "preferredNavApp") }
    }
    var minDelayMinutes: Int {
        didSet { UserDefaults.standard.set(minDelayMinutes, forKey: "minDelayMinutes") }
    }
    var minDelayPercentage: Int {
        didSet { UserDefaults.standard.set(minDelayPercentage, forKey: "minDelayPercentage") }
    }
    var eveningCheckHour: Int {
        didSet { UserDefaults.standard.set(eveningCheckHour, forKey: "eveningCheckHour") }
    }
    var eveningCheckMinute: Int {
        didSet { UserDefaults.standard.set(eveningCheckMinute, forKey: "eveningCheckMinute") }
    }

    init() {
        self.homeAddress = UserDefaults.standard.string(forKey: "homeAddress") ?? ""
        let savedPrep = UserDefaults.standard.integer(forKey: "prepMinutes")
        self.prepMinutes = savedPrep == 0 ? 45 : savedPrep
        let savedBuffer = UserDefaults.standard.integer(forKey: "parkingBufferMinutes")
        self.parkingBufferMinutes = savedBuffer == 0 ? 10 : savedBuffer
        let savedNav = UserDefaults.standard.string(forKey: "preferredNavApp") ?? NavigationApp.appleMaps.rawValue
        self.preferredNavApp = NavigationApp(rawValue: savedNav) ?? .appleMaps
        let savedMinDelay = UserDefaults.standard.integer(forKey: "minDelayMinutes")
        self.minDelayMinutes = savedMinDelay == 0 ? 5 : savedMinDelay
        let savedPct = UserDefaults.standard.integer(forKey: "minDelayPercentage")
        self.minDelayPercentage = savedPct == 0 ? 10 : savedPct
        let savedHour = UserDefaults.standard.object(forKey: "eveningCheckHour") as? Int
        self.eveningCheckHour = savedHour ?? 21
        self.eveningCheckMinute = UserDefaults.standard.integer(forKey: "eveningCheckMinute")
    }
}