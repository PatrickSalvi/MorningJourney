import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                VStack(spacing: 16) {
                    Image(systemName: "sun.horizon.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.orange)
                    Text("No Active Journey")
                        .font(.title2.bold())
                    Text("Tomorrow's first appointment and travel assessment will appear here.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }
                .navigationTitle("Morning Journey")
            }
            .tabItem {
                Label("Morning", systemImage: "alarm")
            }

            NavigationStack {
                List {
                    Section("Evening Check") {
                        Text("Next check scheduled for 9:00 PM")
                        Button("Prepare Tomorrow Now") {
                        }
                    }
                }
                .navigationTitle("Evening Plan")
            }
            .tabItem {
                Label("Evening", systemImage: "moon.stars")
            }

            NavigationStack {
                List {
                    Section("Profile & Origin") {
                        Text("Saved Home Address: Not set")
                        Text("Navigation Provider: Apple Maps")
                    }
                    Section("Delay Thresholds") {
                        Text("Minimum Delay: 5 min or 10%")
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