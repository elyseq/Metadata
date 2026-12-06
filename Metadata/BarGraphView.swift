//
//  BarGraphView.swift
//  Metadata
//
//  Created by Rocky Slaymaker on 12/2/26.
//

import SwiftUI
import Charts


struct YearMonth: Hashable, Equatable, Comparable, CustomStringConvertible, Strideable {
    typealias Stride = Int
    func distance(to other: YearMonth) -> Int { (other.year - self.year) * 12 + (other.month - self.month)}
    func advanced(by n: Int) -> YearMonth {
        let totalMonths = year * 12 + (month - 1) + n
        let newYear = totalMonths >= 0 ? totalMonths / 12 : (totalMonths - 11) / 12
        let newMonth = totalMonths - newYear * 12 + 1
        return YearMonth(year: newYear, month: newMonth)
    }
    
    
    var description: String {
        return "(\(year), \(month))"
    }
    
    static func < (lhs: YearMonth, rhs: YearMonth) -> Bool {
        if lhs.year == rhs.year {
            return lhs.month < rhs.month
        }
        return lhs.year < rhs.year
    }
    
    func toDate() -> Date {
        let calendar = Calendar.current
        var components = DateComponents()
        components.year = year
        components.month = month
        return calendar.date(from: components)!
    }
    
    init(year: Int, month: Int) {
        precondition((1...12).contains(month), "Month must be between 1 and 12")
        self.year = year
        self.month = month
    }
    
    var year: Int
    var month: Int
}





enum WeekDay: Int, CaseIterable {
    case sunday = 1, monday, tuesday, wednessday, thursday, friday, saturday
    var name: String {
        switch self {
        case .sunday: return "Sunday"
        case .monday: return "Monday"
        case .tuesday: return "Tuesday"
        case .wednessday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        case .saturday: return "Saturday"
        }
    }
    var shortName: String {
        switch self {
        case .sunday: return "Sun"
        case .monday: return "Mon"
        case .tuesday: return "Tue"
        case .wednessday: return "Wed"
        case .thursday: return "Thu"
        case .friday: return "Fri"
        case .saturday: return "Sat"
        }
    }
    var letterAbbreviation: String {
        switch self {
        case .sunday: return "S"
        case .monday: return "M"
        case .tuesday: return "T"
        case .wednessday: return "W"
        case .thursday: return "R"
        case .friday: return "F"
        case .saturday: return "U"
        }
        
    }
}

struct BarGraphView: View {
    
    let photosPerHour: [Int: Int] = [0: 10, 1: 12, 2: 4, 3: 15, 4: 13, 5: 11, 6: 14, 7: 10, 10: 12, 11: 4, 12: 15, 13: 13, 14: 11, 15: 14, 16: 10, 17: 12, 18: 4, 19: 15, 20: 13, 21: 11, 22: 14, 23: 10];
    
    let photosPerWeekDay: [WeekDay: Int] = [.sunday: 10, .monday: 12, .tuesday: 4, .wednessday: 15, .thursday: 13, .friday: 11, .saturday: 14];
    
    let photosPerMonthAllTime: [YearMonth: Int] = [.init(year: 2020, month: 1): 100, .init(year: 2020, month: 3): 120, .init(year: 2020, month: 5): 40, .init(year: 2020, month: 6): 110, .init(year: 2020, month: 7): 140, .init(year: 2020, month: 8): 100, .init(year: 2020, month: 9): 120, .init(year: 2021, month: 1): 30, .init(year: 2021, month: 3): 50];
    
    var body: some View {
        ScrollView{
            VStack{
                HourGraphView(photosPerHour: photosPerHour)
                WeekGraphView(photosPerWeekDay: photosPerWeekDay)
                MonthGraphView(photosPerMonthAllTime: photosPerMonthAllTime)
            }
        }
    }
}


struct HourGraphView: View {
    let photosPerHour: [Int: Int];
    var body: some View {
        if photosPerHour.isEmpty {
            ContentUnavailableView(
                "No Photo Data",
                systemImage: "photo.on.rectangle.angled",
                description: Text("Photos per hour will appear here.")
            )
            .frame(height: 300)
        } else {
            Chart {
                ForEach(0..<24, id: \.self) { hour in
                    BarMark(
                        x: .value("Hour", hour),
                        y: .value("Total Count", photosPerHour[hour, default: 0]),
                    )
                    
                }
            }
            .chartXScale(domain: 0...23)
            .chartXAxis {
                AxisMarks(values: .stride(by: 3)) { value in
                    AxisValueLabel {
                        if let hour = value.as(Int.self) {
                            Text(hourLabel(for: hour))
                        }
                    }
                }
            }
            .frame(height: 300)
            .clipShape(.rect(cornerRadius: 15))}
    }
    
    private func hourLabel(for hour: Int) -> String {
            let period = hour < 12 ? "AM" : "PM"
            let displayHour = hour % 12 == 0 ? 12 : hour % 12
            return "\(displayHour)\(period)"
        }
}

struct WeekGraphView: View {
    let photosPerWeekDay: [WeekDay: Int];
    var body: some View {
        if photosPerWeekDay.isEmpty {
            ContentUnavailableView(
                "No Photo Data",
                systemImage: "photo.on.rectangle.angled",
                description: Text("Photos per day will appear here.")
            )
            .frame(height: 300)
        } else {
            Chart {
                ForEach(WeekDay.allCases, id:\.self) { day in
                    BarMark(
                        x: .value("Day", day.shortName),
                        y: .value("Total Count", photosPerWeekDay[day, default: 0])
                    )
                    .cornerRadius(10)
                }
            }
            .frame(height: 300)
            .clipShape(.rect(cornerRadius: 15))
        }
    }
    
}


struct MonthGraphView: View {
    let photosPerMonthAllTime: [YearMonth: Int]

    private struct DataPoint: Identifiable {
        let month: YearMonth
        let date: Date
        let count: Int
        var id: YearMonth { month }
    }

    private var dataPoints: [DataPoint] {
        guard
            let first: YearMonth = photosPerMonthAllTime.keys.min(),
            let last: YearMonth = photosPerMonthAllTime.keys.max()
        else {
            return []
        }

        return Array(first...last).compactMap { month in
            let date = month.toDate()
            return DataPoint(
                month: month,
                date: date,
                count: photosPerMonthAllTime[month, default: 0]
            )
        }
    }

    var body: some View {
        let points = dataPoints

        if points.isEmpty {
            ContentUnavailableView(
                "No Photo Data",
                systemImage: "photo.on.rectangle.angled",
                description: Text("Photos per month will appear here.")
            )
            .frame(height: 300)
        } else {
            Chart(points) { point in
                LineMark(
                    x: .value("Month", point.date, unit: .month),
                    y: .value("Total Count", point.count)
                )
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                .foregroundStyle(.blue)

                AreaMark(
                    x: .value("Month", point.date, unit: .month),
                    y: .value("Total Count", point.count)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(
                    .linearGradient(
                        colors: [.blue.opacity(0.35), .blue.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 6)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.month(.abbreviated).year(.twoDigits))
                }
            }
            .frame(height: 300)
        }
    }
}
        

#Preview {
    BarGraphView()
}
