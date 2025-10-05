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
    @State private var duration: TimeInterval = 600 // 10 minutes in seconds

    private var durationOptions: [TimeInterval] {
        var options: [TimeInterval] = []
        // 10 mins to 1 hour in 5 min increments
        for minutes in stride(from: 10, through: 60, by: 5) {
            options.append(TimeInterval(minutes * 60))
        }
        // 1 hour 5 mins to 2 hours in 5 min increments
        for minutes in stride(from: 65, through: 120, by: 5) {
            options.append(TimeInterval(minutes * 60))
        }
        return options
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours == 0 {
            return "\(minutes) minutes"
        } else if minutes == 0 {
            return "\(hours) hour"
        } else {
            return "\(hours) hour \(minutes) minutes"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        VStack(spacing: 20) {
                            ZStack {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 80, height: 80)
                                Image(systemName: "figure.pool.swim")
                                    .font(.system(size: 40))
                                    .foregroundColor(.customBlue)
                            }
                            Text("Swim")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                        }
                        Spacer()
                    }
      
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                .listRowBackground(Color.clear)

                Section {
                    DatePicker("Start Time", selection: $startTime)

                    Picker("Duration", selection: $duration) {
                        ForEach(durationOptions, id: \.self) { seconds in
                            Text(formatDuration(seconds)).tag(seconds)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundColor(.primary)
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(action: {
                        saveWorkout()
                    }) {
                        Image(systemName: "checkmark")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                }
            }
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
