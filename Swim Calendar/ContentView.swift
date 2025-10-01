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
        ZStack(alignment: .top) {
            CalendarView(healthKitManager: healthKitManager, currentDate: $currentDate)
                .task {
                    healthKitManager.requestAuthorization()
                }

            // Glass navigation bar
            VStack {
                Spacer()
                HStack {
                    Text("Swim Calendar")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 50)
            }
            .frame(height: 150)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
            .mask(
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(.black)
                    LinearGradient(
                        colors: [.black, .black.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 40)
                }
            )
            .ignoresSafeArea(edges: .top)
        }
    }
}

#Preview {
    ContentView()
}
