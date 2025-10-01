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

    private let calendar = Calendar.current
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20, pinnedViews: []) {
                ForEach(monthsToShow, id: \.self) { month in
                    MonthView(
                        month: month,
                        swimWorkoutDates: healthKitManager.swimWorkoutDates,
                        calendar: calendar
                    )
                }
            }
            .padding(.horizontal)
        }
        .onAppear {
            healthKitManager.loadSwimWorkouts()
        }
    }

    private var monthsToShow: [Date] {
        let startDate = calendar.date(byAdding: .month, value: -6, to: currentDate) ?? currentDate
        let endDate = calendar.date(byAdding: .month, value: 6, to: currentDate) ?? currentDate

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
                .padding(.horizontal)

            VStack(spacing: 8) {
                // Weekday headers
                HStack(spacing: 8) {
                    ForEach(weekDayHeaders, id: \.self) { day in
                        Text(day)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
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
    let dayFormatter: DateFormatter

    var body: some View {
        ZStack {
            Circle()
                .fill(hasSwimWorkout ? Color.blue : Color.clear)
                .frame(width: 40, height: 40)

            if hasSwimWorkout {
                Circle()
                    .stroke(Color.blue.opacity(0.3), lineWidth: 2)
                    .frame(width: 44, height: 44)
            }

            Text(dayFormatter.string(from: date))
                .font(.system(size: 16, weight: hasSwimWorkout ? .bold : .regular))
                .foregroundColor(hasSwimWorkout ? .white : .primary)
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
