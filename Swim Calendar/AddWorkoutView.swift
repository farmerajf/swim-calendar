//
//  AddWorkoutView.swift
//  Swim Calendar
//
//  Created by Adam Farmer on 5/10/2025.
//

import SwiftUI

struct AddWorkoutView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var healthKitManager: HealthKitManager

    @State private var startTime = Date()
    @State private var duration: TimeInterval = 3600 // 1 hour in seconds

    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Details") {
                    DatePicker("Start Time", selection: $startTime)

                    HStack {
                        Text("Duration")
                        Spacer()
                        Text(durationString)
                            .foregroundColor(.secondary)
                    }

                    Picker("Hours", selection: durationHours) {
                        ForEach(0..<24) { hour in
                            Text("\(hour) hr").tag(hour)
                        }
                    }
                    .pickerStyle(.wheel)

                    Picker("Minutes", selection: durationMinutes) {
                        ForEach(0..<60) { minute in
                            Text("\(minute) min").tag(minute)
                        }
                    }
                    .pickerStyle(.wheel)
                }
            }
            .navigationTitle("Add Swim Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveWorkout()
                    }
                }
            }
        }
    }

    private var durationHours: Binding<Int> {
        Binding(
            get: { Int(duration / 3600) },
            set: { newHours in
                duration = TimeInterval(newHours * 3600 + durationMinutes.wrappedValue * 60)
            }
        )
    }

    private var durationMinutes: Binding<Int> {
        Binding(
            get: { Int((duration.truncatingRemainder(dividingBy: 3600)) / 60) },
            set: { newMinutes in
                duration = TimeInterval(durationHours.wrappedValue * 3600 + newMinutes * 60)
            }
        )
    }

    private var durationString: String {
        let hours = Int(duration / 3600)
        let minutes = Int((duration.truncatingRemainder(dividingBy: 3600)) / 60)

        if hours > 0 && minutes > 0 {
            return "\(hours) hr \(minutes) min"
        } else if hours > 0 {
            return "\(hours) hr"
        } else {
            return "\(minutes) min"
        }
    }

    private func saveWorkout() {
        healthKitManager.saveWorkout(startTime: startTime, duration: duration)
        dismiss()
    }
}

#Preview {
    AddWorkoutView(healthKitManager: HealthKitManager())
}
