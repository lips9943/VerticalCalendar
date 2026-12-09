//
//  VCCalendarManager.swift
//  VerticalCalendar
//
//  Created by 고혁준 on 9/25/25.
//
import Foundation

public protocol VCCalendarManager {
    var calendar: Calendar { get }
    var locale: Locale { get }
    var startDate: Date { get }
    var endDate: Date { get }

    associatedtype MainCalendar: VCCalendar
    func createCalendars() throws(VCError) -> [MainCalendar]
    func createCalendar(at date: Date) throws(VCError) -> MainCalendar
}

public extension VCCalendarManager {
    func create(at date: Date) throws(VCError) -> (Date, [Date]) {
        guard let firstDayOfMonth = date.atFirstDayOfMonth(calendar) else { throw VCCreationError.invalidDateFormat(date) }
        guard let rangeOfDaysInMonth = calendar.range(of: .day, in: .month, for: firstDayOfMonth) else { throw VCCreationError.invalidDateFormat(firstDayOfMonth) }
        var days: [Date] = []
        var dayDate = firstDayOfMonth
        for _ in rangeOfDaysInMonth {
            days.append(dayDate)
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: dayDate) else { throw VCCreationError.invalidDateFormat(dayDate) }
            dayDate = nextDay
        }
        
        return (date, days)
    }
    
    func createEmptyDate(at month: Date) throws(VCError) -> [Date] {
        guard let firstDayOfMonth = month.atFirstDayOfMonth(calendar) else { throw VCCreationError.invalidDateFormat(month) }
        let weekDay = calendar.component(.weekday, from: firstDayOfMonth)
        var items: [Date] = []
        for _ in 1..<weekDay {
            items.append(month)
        }
        return items
    }
}

open class DefaultVCCalendarManager: VCCalendarManager {
    public typealias MainCalendar = DefaultVCCalendar
    public let calendar: Calendar
    public let locale: Locale
    public let startDate: Date
    public let endDate: Date
    
    public init(calendar: Calendar, locale: Locale, startDate: Date, endDate: Date) {
        self.calendar = calendar
        self.locale = locale
        self.startDate = startDate
        self.endDate = endDate
    }
    
    public init(yearsBetweenNow: Int = 10) {
        let now = Date()
        let calendar = Calendar.current
        self.calendar = calendar
        self.locale = Locale.current
        self.startDate = calendar.date(byAdding: .year, value: -(yearsBetweenNow / 2), to: now)!
        self.endDate = calendar.date(byAdding: .year, value: yearsBetweenNow / 2, to: now)!
    }
    
    open func createCalendars() throws(VCError) -> [DefaultVCCalendar] {
        var calendars: [DefaultVCCalendar] = []
        var currentDate = startDate
        while currentDate <= endDate {
            calendars.append(try createCalendar(at: currentDate))
            currentDate = calendar.date(byAdding: .month, value: 1, to: currentDate)!
        }
        return calendars
    }
    
    open func createCalendar(at date: Date) throws(VCError) -> DefaultVCCalendar {
        let calendar = try self.create(at: date)
        let month = DefaultVCMonth(calendar: self.calendar, locale: locale, date: calendar.0)
        let days: [DefaultVCDay] = try self.createEmptyDate(at: date)
            .map { DefaultVCDay(calendar: self.calendar, locale: locale, date: $0, isPrevMonthDay: true)} + calendar.1
            .map { DefaultVCDay(calendar: self.calendar, locale: locale, date: $0, isPrevMonthDay: false)}
        return DefaultVCCalendar(month: month, days: days)
    }
}

