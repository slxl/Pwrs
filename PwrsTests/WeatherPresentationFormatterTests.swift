//
//  WeatherPresentationFormatterTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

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

    @Test func dailyLabelsUseTodayThenWeekday() {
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

        let presentation = formatter.makePresentation(from: payload)
        #expect(presentation.dailyItems.count == 2)
        #expect(presentation.dailyItems[0].dayText == "Today")
        #expect(presentation.dailyItems[1].dayText == "Tue")
        #expect(presentation.dailyItems[0].lowText == "5°")
        #expect(presentation.dailyItems[0].highText == "12°")
    }
}
