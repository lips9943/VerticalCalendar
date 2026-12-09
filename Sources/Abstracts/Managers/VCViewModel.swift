//
//  VCViewModel.swift
//  VerticalCalendar
//
//  Created by 고혁준 on 9/25/25.
//
import Foundation
import Combine

public protocol VCViewModel: ObservableObject {
    associatedtype MainCalendar: VCCalendar
    associatedtype CalendarManager: VCCalendarManager
    var calendarManager: CalendarManager { get }
    var indexManager: VCIndexingManager { get }
    var calendars: [MainCalendar] { set get }
}

open class DefaultVCViewModel: VCViewModel {
    public lazy var calendars: [DefaultVCCalendar] = []
    
    public let calendarManager: DefaultVCCalendarManager
    public let indexManager: VCIndexingManager
    
    public init(calendarManager: DefaultVCCalendarManager) {
        self.calendarManager = calendarManager
        self.indexManager = .init(calendar: calendarManager.calendar)
    }
    
    public func initialize() throws {
        self.calendars = try calendarManager.createCalendars()
    }
}
