//
//  ContentView.swift
//  Swim Calendar
//
//  Created by Adam Farmer on 30/9/2025.
//

import SwiftUI
import HealthKit
import Combine

struct ContentView: View {
    @StateObject private var healthKitManager = HealthKitManager()
    @State private var currentDate = Date()

    var body: some View {
        NavigationView {
            CalendarView(healthKitManager: healthKitManager, currentDate: $currentDate)
                .navigationTitle("Swim Calendar")
                .task {
                    healthKitManager.requestAuthorization()
                }
        }
    }
}

#Preview {
    ContentView()
}
