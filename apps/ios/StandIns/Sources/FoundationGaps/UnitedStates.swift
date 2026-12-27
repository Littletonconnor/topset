import Foundation

// The iPhone the tests run on is set to the United States, and Linux has no such setting: Foundation there
// always answers "world English", which writes 4 Jan and starts the week on a Monday. These take the place of
// Foundation's own getters when a test is linked, so its date and number styles use them too.

private let unitedStates = Locale(identifier: "en_US")

private func unitedStatesCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = unitedStates
    calendar.timeZone = .current
    return calendar
}

@_silgen_name("$s20FoundationEssentials6LocaleV7currentACvgZ")
public func standInCurrentLocale(_: Locale.Type) -> Locale { unitedStates }

@_silgen_name("$s20FoundationEssentials6LocaleV19autoupdatingCurrentACvgZ")
public func standInAutoupdatingLocale(_: Locale.Type) -> Locale { unitedStates }

@_silgen_name("$s20FoundationEssentials8CalendarV7currentACvgZ")
public func standInCurrentCalendar(_: Calendar.Type) -> Calendar { unitedStatesCalendar() }

@_silgen_name("$s20FoundationEssentials8CalendarV19autoupdatingCurrentACvgZ")
public func standInAutoupdatingCalendar(_: Calendar.Type) -> Calendar { unitedStatesCalendar() }
