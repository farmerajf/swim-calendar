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
        let bodyMassType = HKQuantityType.quantityType(forIdentifier: .bodyMass)!
        let activeEnergyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!

        let readTypes: Set<HKObjectType> = [workoutType, bodyMassType]
        let writeTypes: Set<HKSampleType> = [workoutType, activeEnergyType]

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

        // Get user's weight to calculate calories
        getMostRecentWeight { [weak self] weight in
            guard let self = self else { return }

            let weightKg = weight ?? 70.0 // Default to 70kg if no weight available

            if let weight = weight {
                print("Using weight from HealthKit: \(weight) kg")
            } else {
                print("No weight found in HealthKit, using default: 70.0 kg")
            }

            let activeCalories = self.calculateActiveCalories(durationHours: duration / 3600, weightKg: weightKg)

            // Create the workout with energy burned
            let workout = HKWorkout(
                activityType: .swimming,
                start: startTime,
                end: endTime,
                duration: duration,
                totalEnergyBurned: HKQuantity(unit: .kilocalorie(), doubleValue: activeCalories),
                totalDistance: nil,
                metadata: nil
            )

            // Save the workout first
            self.healthStore.save(workout) { success, error in
                if success {
                    // Now create and save the active energy sample
                    guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else {
                        print("Failed to get activeEnergyBurned type")
                        return
                    }

                    let energyQuantity = HKQuantity(unit: .kilocalorie(), doubleValue: activeCalories)
                    let energySample = HKQuantitySample(
                        type: energyType,
                        quantity: energyQuantity,
                        start: startTime,
                        end: endTime
                    )

                    // Save the energy sample
                    self.healthStore.save(energySample) { sampleSuccess, sampleError in
                        if sampleSuccess {
                            // Associate the energy sample with the workout
                            self.healthStore.add([energySample], to: workout) { addSuccess, addError in
                                DispatchQueue.main.async {
                                    if addSuccess {
                                        print("Workout saved successfully with \(activeCalories) kcal and associated energy sample")
                                        self.loadSwimWorkouts()
                                    } else {
                                        print("Failed to associate energy sample: \(addError?.localizedDescription ?? "Unknown error")")
                                    }
                                }
                            }
                        } else {
                            print("Failed to save energy sample: \(sampleError?.localizedDescription ?? "Unknown error")")
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        print("Failed to save workout: \(error?.localizedDescription ?? "Unknown error")")
                    }
                }
            }
        }
    }

    private func getMostRecentWeight(completion: @escaping (Double?) -> Void) {
        guard let bodyMassType = HKQuantityType.quantityType(forIdentifier: .bodyMass) else {
            completion(nil)
            return
        }

        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let query = HKSampleQuery(
            sampleType: bodyMassType,
            predicate: nil,
            limit: 1,
            sortDescriptors: [sortDescriptor]
        ) { _, samples, error in
            guard let sample = samples?.first as? HKQuantitySample else {
                completion(nil)
                return
            }

            let weightKg = sample.quantity.doubleValue(for: HKUnit.gramUnit(with: .kilo))
            completion(weightKg)
        }

        healthStore.execute(query)
    }

    private func calculateActiveCalories(durationHours: Double, weightKg: Double) -> Double {
        // MET value for moderate-vigorous swimming
        let metValue = 8.0

        // Formula: Calories = MET × weight(kg) × duration(hours)
        return metValue * weightKg * durationHours
    }
}
