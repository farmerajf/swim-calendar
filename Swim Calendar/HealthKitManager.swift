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

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("Health data is not available on this device")
            return
        }

        let workoutType = HKWorkoutType.workoutType()
        let readTypes: Set<HKObjectType> = [workoutType]

        healthStore.requestAuthorization(toShare: [], read: readTypes) { [weak self] success, error in
            DispatchQueue.main.async {
                if success {
                    self?.isAuthorized = true
                    self?.loadSwimWorkouts()
                } else {
                    print("HealthKit authorization failed: \(error?.localizedDescription ?? "Unknown error")")
                }
            }
        }
    }

    func loadSwimWorkouts() {
        let workoutType = HKWorkoutType.workoutType()
        let swimmingPredicate = HKQuery.predicateForWorkouts(with: .running)

        let query = HKSampleQuery(
            sampleType: workoutType,
            predicate: swimmingPredicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [NSSortDescriptor(key: "startDate", ascending: false)]
        ) { [weak self] _, samples, error in
            if let error = error {
                print("Error fetching swim workouts: \(error.localizedDescription)")
                return
            }

            guard let workouts = samples as? [HKWorkout] else {
                print("No swim workouts found")
                return
            }

            DispatchQueue.main.async {
                let workoutDates = Set(workouts.map { workout in
                    Calendar.current.startOfDay(for: workout.startDate)
                })
                self?.swimWorkoutDates = workoutDates
            }
        }

        healthStore.execute(query)
    }
}
