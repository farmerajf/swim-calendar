//
//  CalendarView.swift
//  Swim Calendar
//
//  Created by Adam Farmer on 30/9/2025.
//

import SwiftUI
import Combine

struct CalendarView: View {
    @ObservedObject var healthKitManager: HealthKitManager
    @Binding var currentDate: Date
    @State private var scrollToToday = false
    @State private var showingAddWorkout = false

    private let calendar: Calendar = {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Monday
        return cal
    }()
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    var body: some View {
        ZStack {
            ZStack(alignment: .bottomLeading) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 20, pinnedViews: []) {
                            ForEach(monthsToShow, id: \.self) { month in
                                MonthView(
                                    month: month,
                                    swimWorkoutDates: healthKitManager.swimWorkoutDates,
                                    calendar: calendar,
                                    today: Date()
                                )
                                .id(monthID(for: month))
                            }
                        }
                        .padding(.horizontal)
                    }
                    .onAppear {
                        proxy.scrollTo(monthID(for: Date()), anchor: .top)
                    }
                    .onChange(of: scrollToToday) { _, _ in
                        withAnimation {
                            proxy.scrollTo(monthID(for: Date()), anchor: .top)
                        }
                    }
                }

                GlassEffectContainer {
                    HStack(spacing: 12) {
                        Button(action: {
                            scrollToToday.toggle()
                        }) {
                            Text("Today")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                        }
                        .glassEffect(.regular.interactive())

                        Button(action: {
                            showingAddWorkout = true
                        }) {
                            Image(systemName: "plus")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 10)
                        }
                        .glassEffect(.regular.tint(.customBlue.opacity(0.8)).interactive())
                    }
                    .padding()
                }
            }
            .disabled(healthKitManager.isLoading)
            .blur(radius: healthKitManager.isLoading ? 3 : 0)

            if healthKitManager.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.primary)
                    Text("Loading workouts...")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.5))
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: healthKitManager.isLoading)
        .sheet(isPresented: $showingAddWorkout) {
            AddWorkoutView(healthKitManager: healthKitManager)
        }
    }

    private func monthID(for date: Date) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        return "\(components.year ?? 0)-\(components.month ?? 0)"
    }

    private var monthsToShow: [Date] {
        let startDate = calendar.date(byAdding: .month, value: -11, to: currentDate) ?? currentDate
        let endDate = currentDate

        var months: [Date] = []
        var currentMonth = startDate

        while currentMonth <= endDate {
            months.append(currentMonth)
            currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
        }

        return months
    }
}

struct MonthView: View {
    let month: Date
    let swimWorkoutDates: Set<Date>
    let calendar: Calendar
    let today: Date

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    private let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(dateFormatter.string(from: month))
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .padding(.horizontal)

            VStack(spacing: 8) {
                // Weekday headers
                HStack(spacing: 8) {
                    ForEach(weekDayHeaders, id: \.self) { day in
                        Text(day)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                    }
                }

                // Days grid
                ForEach(0..<numberOfWeeks, id: \.self) { weekIndex in
                    HStack(spacing: 8) {
                        ForEach(0..<7, id: \.self) { dayIndex in
                            let index = weekIndex * 7 + dayIndex
                            if index < daysInMonth.count, let date = daysInMonth[index] {
                                DayView(
                                    date: date,
                                    hasSwimWorkout: hasSwimWorkout(for: date),
                                    isToday: calendar.isDate(date, inSameDayAs: today),
                                    dayFormatter: dayFormatter
                                )
                                .frame(maxWidth: .infinity)
                            } else {
                                Text("")
                                    .frame(maxWidth: .infinity, minHeight: 40)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.primary.opacity(0.1))
        )
    }

    private var weekDayHeaders: [String] {
        calendar.shortWeekdaySymbols
    }

    private var daysInMonth: [Date?] {
        guard let monthRange = calendar.range(of: .day, in: .month, for: month),
              let firstDayOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) else {
            return []
        }

        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth)
        let numberOfDays = monthRange.count

        var days: [Date?] = []

        for _ in 1..<firstWeekday {
            days.append(nil)
        }

        for day in 1...numberOfDays {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDayOfMonth) {
                days.append(date)
            }
        }

        return days
    }

    private var numberOfWeeks: Int {
        Int(ceil(Double(daysInMonth.count) / 7.0))
    }

    private func hasSwimWorkout(for date: Date) -> Bool {
        swimWorkoutDates.contains { workoutDate in
            calendar.isDate(workoutDate, inSameDayAs: date)
        }
    }
}

struct DayView: View {
    let date: Date
    let hasSwimWorkout: Bool
    let isToday: Bool
    let dayFormatter: DateFormatter

    var body: some View {
        ZStack {
            Circle()
                .fill(hasSwimWorkout ? Color.customBlue.opacity(0.7) : Color.clear)
                .frame(width: 40, height: 40)

            if hasSwimWorkout {
                Circle()
                    .stroke(Color.customBlue.opacity(0.9), lineWidth: 2)
                    .frame(width: 44, height: 44)
            }

            if isToday {
                Circle()
                    .stroke(Color.primary, lineWidth: 2.5)
                    .frame(width: 40, height: 40)
            }

            Text(dayFormatter.string(from: date))
                .font(.system(size: 16, weight: hasSwimWorkout ? .bold : .semibold))
                .foregroundColor(.primary)
        }
        .frame(height: 40)
    }
}

#Preview {
    CalendarView(
        healthKitManager: HealthKitManager(),
        currentDate: .constant(Date())
    )
}
