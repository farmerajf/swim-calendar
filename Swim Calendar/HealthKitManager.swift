//
//  HealthKitManager.swift
//  Swim Calendar
//
//  Created by Adam Farmer on 30/9/2025.
//

import Foundation
import HealthKit
import Combine

class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()
    @Published var swimWorkoutDates: Set<Date> = []
    @Published var isAuthorized = false
    @Published var isLoading = true

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("Health data is not available on this device")
            isLoading = false
            return
        }

        let workoutType = HKWorkoutType.workoutType()
        let readTypes: Set<HKObjectType> = [workoutType]
        let writeTypes: Set<HKSampleType> = [workoutType]

        healthStore.requestAuthorization(toShare: writeTypes, read: readTypes) { [weak self] success, error in
            DispatchQueue.main.async {
                if success {
                    self?.isAuthorized = true
                    self?.loadSwimWorkouts()
                } else {
                    print("HealthKit authorization failed: \(error?.localizedDescription ?? "Unknown error")")
                    self?.isLoading = false
                }
            }
        }
    }

    func loadSwimWorkouts() {
        isLoading = true

        let workoutType = HKWorkoutType.workoutType()
        let swimmingPredicate = HKQuery.predicateForWorkouts(with: .swimming)

        let query = HKSampleQuery(
            sampleType: workoutType,
            predicate: swimmingPredicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [NSSortDescriptor(key: "startDate", ascending: false)]
        ) { [weak self] _, samples, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Error fetching swim workouts: \(error.localizedDescription)")
                    self?.isLoading = false
                    return
                }

                guard let workouts = samples as? [HKWorkout] else {
                    print("No swim workouts found")
                    self?.isLoading = false
                    return
                }

                let workoutDates = Set(workouts.map { workout in
                    Calendar.current.startOfDay(for: workout.startDate)
                })
                self?.swimWorkoutDates = workoutDates

                // Delay hiding loading indicator to allow UI to render
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self?.isLoading = false
                }
            }
        }

        healthStore.execute(query)
    }

    func saveWorkout(startTime: Date, duration: TimeInterval) {
        let endTime = startTime.addingTimeInterval(duration)

        let workout = HKWorkout(
            activityType: .swimming,
            start: startTime,
            end: endTime
        )

        healthStore.save(workout) { [weak self] success, error in
            DispatchQueue.main.async {
                if success {
                    print("Workout saved successfully")
                    self?.loadSwimWorkouts()
                } else {
                    print("Failed to save workout: \(error?.localizedDescription ?? "Unknown error")")
                }
            }
        }
    }
}
