import SwiftUI

struct ContentView: View {
    @State private var settings = UserSettings()
    @State private var calendarManager = CalendarManager()
    @State private var overrideOrigin = ""

    var eveningTimeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: settings.eveningCheckHour, minute: settings.eveningCheckMinute, second: 0, of: Date()) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                settings.eveningCheckHour = comps.hour ?? 21
                settings.eveningCheckMinute = comps.minute ?? 0
            }
        )
    }

    var body: some View {
        TabView {
            // TAB 1: MORNING DASHBOARD
            NavigationStack {
                VStack(spacing: 16) {
                    if let appt = calendarManager.firstAppointment {
                        Image(systemName: "car.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.blue)
                        Text(appt.title)
                            .font(.title2.bold())
                        Text(appt.startDate.formatted(date: .abbreviated, time: .shortened))
                            .font(.headline)
                        Text(appt.location ?? "Missing destination address")
                            .foregroundStyle(appt.location == nil ? .red : .secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    } else {
                        Image(systemName: "sun.horizon.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.orange)
                        Text("No Active Journey")
                            .font(.title2.bold())
                        Text(calendarManager.statusMessage)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    }
                }
                .navigationTitle("Morning Journey")
            }
            .tabItem {
                Label("Morning", systemImage: "alarm")
            }

            // TAB 2: EVENING PLANNING
            NavigationStack {
                List {
                    Section("Tomorrow's Check") {
                        DatePicker("Nightly Check Time", selection: eveningTimeBinding, displayedComponents: .hourAndMinute)
                        TextField("Override Start Address (Optional)", text: $overrideOrigin)
                        Button("Prepare Tomorrow Now") {
                            Task {
                                await calendarManager.requestAccessAndFetchTomorrow()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Section("Status") {
                        Text(calendarManager.statusMessage)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("Evening Plan")
            }
            .tabItem {
                Label("Evening", systemImage: "moon.stars")
            }

            // TAB 3: PERSONAL SETTINGS
            NavigationStack {
                Form {
                    Section("Home & Navigation") {
                        TextField("Saved Home Address", text: $settings.homeAddress)
                        Picker("Navigation App", selection: $settings.preferredNavApp) {
                            ForEach(NavigationApp.allCases) { app in
                                Text(app.rawValue).tag(app)
                            }
                        }
                    }

                    Section("Morning Routine") {
                        Stepper("Prep Time: \(settings.prepMinutes) min", value: $settings.prepMinutes, in: 5...180, step: 5)
                        Stepper("Parking / Walk Buffer: \(settings.parkingBufferMinutes) min", value: $settings.parkingBufferMinutes, in: 0...60, step: 5)
                    }

                    Section("Delay Alert Thresholds") {
                        Stepper("Min Delay: \(settings.minDelayMinutes) min", value: $settings.minDelayMinutes, in: 1...60)
                        Stepper("Or Journey %: \(settings.minDelayPercentage)%", value: $settings.minDelayPercentage, in: 5...50, step: 5)
                    }
                }
                .navigationTitle("Settings")
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
        }
    }
}