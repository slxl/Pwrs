//
//  WeatherPresentationFormatterTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

struct WeatherPresentationFormatterTests {

    @Test func metadataUsesGPSForRealCoordinate() {
        let formatter = WeatherPresentationFormatter()
        let payload = LoadedWeather(
            source: .network,
            coordinate: TestFixtures.coordinate(usedFallback: false),
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.metadataText == "GPS • Live")
    }

    @Test func metadataUsesPermissionMessageForDeniedLocation() {
        let formatter = WeatherPresentationFormatter()
        let payload = LoadedWeather(
            source: .cache,
            coordinate: TestFixtures.coordinate(usedFallback: true, fallbackReason: .permissionDenied),
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.metadataText == "Location off (Settings) — default city • Cache")
    }

    @Test func dailyLabelsUseTodayThenLocalizedWeekday() {
        let formatter = WeatherPresentationFormatter()
        let forecast = WeatherForecast(
            hourly: [],
            daily: [
                WeatherDailyForecast(
                    date: "2026-03-30",
                    dateEpoch: 1,
                    minTemperatureC: 5,
                    maxTemperatureC: 12,
                    condition: WeatherCondition(text: "Cloudy", icon: "", code: 1003)
                ),
                WeatherDailyForecast(
                    date: "2026-03-31",
                    dateEpoch: 2,
                    minTemperatureC: 4,
                    maxTemperatureC: 11,
                    condition: WeatherCondition(text: "Cloudy", icon: "", code: 1003)
                )
            ]
        )
        let payload = LoadedWeather(
            source: .network,
            coordinate: TestFixtures.coordinate(),
            current: TestFixtures.currentResponse(),
            forecast: forecast
        )

        // Formatter parses input date with POSIX locale, then formats weekday using Locale.current.
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        let date = df.date(from: "2026-03-31")!
        let outputDF = DateFormatter()
        outputDF.locale = .current
        outputDF.dateFormat = "EEE"
        let expectedWeekday = outputDF.string(from: date)

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.dailyItems.count == 2)
        #expect(presentation.dailyItems[0].dayText == "Today")
        #expect(presentation.dailyItems[1].dayText == expectedWeekday)
        #expect(presentation.dailyItems[0].lowText == "5°")
        #expect(presentation.dailyItems[0].highText == "12°")
    }

    @Test func hourlyPresentationIncludesAllProvidedHours() {
        let formatter = WeatherPresentationFormatter()
        let hourly: [WeatherHourlyForecast] = (0..<30).map { hourOffset in
            let date = hourOffset < 14 ? "2026-03-30" : "2026-03-31"
            let hour = hourOffset % 24
            return WeatherHourlyForecast(
                timeEpoch: 1_743_321_600 + hourOffset * 3600,
                timeLabel: "\(date) \(String(format: "%02d", hour)):00",
                temperatureC: Double(5 + hourOffset),
                condition: WeatherCondition(text: "Cloudy", icon: "", code: 1003)
            )
        }

        let forecast = WeatherForecast(
            hourly: hourly,
            daily: [
                WeatherDailyForecast(
                    date: "2026-03-30",
                    dateEpoch: 1,
                    minTemperatureC: 5,
                    maxTemperatureC: 20,
                    condition: WeatherCondition(text: "Cloudy", icon: "", code: 1003)
                ),
                WeatherDailyForecast(
                    date: "2026-03-31",
                    dateEpoch: 2,
                    minTemperatureC: 7,
                    maxTemperatureC: 22,
                    condition: WeatherCondition(text: "Cloudy", icon: "", code: 1003)
                )
            ]
        )

        let payload = LoadedWeather(
            source: .network,
            coordinate: TestFixtures.coordinate(),
            current: TestFixtures.currentResponse(),
            forecast: forecast
        )

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.hourlyItems.count == 30)
    }

    @Test func moodIsSetFromConditionCode() {
        let formatter = WeatherPresentationFormatter()
        let payload = LoadedWeather(
            source: .network,
            coordinate: TestFixtures.coordinate(),
            current: TestFixtures.currentResponse(conditionCode: 1000),
            forecast: TestFixtures.domainForecast()
        )

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.mood == .clear)
    }
}
