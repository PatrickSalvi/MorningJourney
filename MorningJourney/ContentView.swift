import SwiftUI

struct ContentView: View {
    @State private var settings = UserSettings()
    @State private var calendarManager = CalendarManager()
    @State private var journeyEngine = JourneyEngine()
    @State private var alarmManager = AlarmNotificationManager()
    @State private var overrideOrigin = ""

    var activeOrigin: String {
        let trimmedOverride = overrideOrigin.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedOverride.isEmpty ? settings.homeAddress : trimmedOverride
    }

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
                ScrollView {
                    VStack(spacing: 16) {
                        if journeyEngine.isCalculating {
                            ProgressView("Calculating tomorrow's route...")
                                .padding(.top, 40)
                        } else if let plan = journeyEngine.currentPlan {
                            // Appointment Header
                            VStack(spacing: 4) {
                                Text("TOMORROW'S FIRST APPOINTMENT")
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                                Text(plan.appointmentTitle)
                                    .font(.title2.bold())
                                Text(plan.appointmentTime.formatted(date: .abbreviated, time: .shortened))
                                    .font(.headline)
                                    .foregroundStyle(.blue)
                                Text(plan.destinationAddress)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))

                            // Wake Up & Leave Times
                            HStack(spacing: 12) {
                                VStack(spacing: 6) {
                                    Text("WAKE UP")
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                    Text(plan.recommendedWakeUpTime.formatted(date: .omitted, time: .shortened))
                                        .font(.title.bold())
                                        .foregroundStyle(plan.shouldTriggerEarlyAlert ? .orange : .primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))

                                VStack(spacing: 6) {
                                    Text("LEAVE BY")
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                    Text(plan.recommendedLeaveTime.formatted(date: .omitted, time: .shortened))
                                        .font(.title.bold())
                                        .foregroundStyle(plan.shouldTriggerEarlyAlert ? .orange : .primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
                            }

                            // Alarm Status Banner
                            HStack(spacing: 10) {
                                Image(systemName: "alarm.waves.left.and.right.fill")
                                    .foregroundStyle(plan.shouldTriggerEarlyAlert ? .orange : .green)
                                Text(alarmManager.alarmStatusMessage)
                                    .font(.subheadline)
                                Spacer()
                            }
                            .padding()
                            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))

                            // 4-Factor Delay Breakdown
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Four-Factor Delay Assessment")
                                        .font(.headline)
                                    Spacer()
                                    Text("+\(plan.delays.totalExtraMinutes) min")
                                        .font(.headline)
                                        .foregroundStyle(plan.shouldTriggerEarlyAlert ? .orange : .green)
                                }
                                Divider()
                                DelayRow(title: "Traffic Delay", minutes: plan.delays.trafficMinutes)
                                DelayRow(title: "Severe Weather", minutes: plan.delays.weatherMinutes)
                                DelayRow(title: "Road Closure", minutes: plan.delays.roadClosureMinutes)
                                DelayRow(title: "Normal Variation", minutes: plan.delays.normalVariationMinutes)
                            }
                            .padding()
                            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))

                        } else {
                            Image(systemName: "sun.horizon.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(.orange)
                                .padding(.top, 40)
                            Text("No Active Journey")
                                .font(.title2.bold())
                            Text(journeyEngine.errorMessage ?? calendarManager.statusMessage)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                        }
                    }
                    .padding()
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
                                if let appt = calendarManager.firstAppointment {
                                    await journeyEngine.calculateJourney(
                                        appointment: appt,
                                        originAddress: activeOrigin,
                                        settings: settings
                                    )
                                    if let plan = journeyEngine.currentPlan {
                                        await alarmManager.scheduleWakeUp(for: plan)
                                    }
                                } else {
                                    journeyEngine.currentPlan = nil
                                    await alarmManager.cancelScheduledAlarmAndNotifyNoPlans()
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Section("Status") {
                        if let error = journeyEngine.errorMessage {
                            Text(error)
                                .foregroundStyle(.red)
                        } else {
                            Text(calendarManager.statusMessage)
                                .foregroundStyle(.secondary)
                            Text(alarmManager.alarmStatusMessage)
                                .foregroundStyle(.secondary)
                        }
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

struct DelayRow: View {
    let title: String
    let minutes: Int

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text("+\(minutes) min")
                .bold()
                .foregroundStyle(minutes > 0 ? .orange : .primary)
        }
        .font(.subheadline)
    }
}