//
//  WeatherForecastMapperTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

struct WeatherForecastMapperTests {

    @Test func mapperBuildsHourlyAndDailyFromTwoDays() throws {
        let current = TestFixtures.currentResponse(lastUpdated: "2026-03-30 10:00")
        let day0 = TestFixtures.forecastDay(
            date: "2026-03-30",
            dateEpoch: 1,
            hourTemps: [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
            startEpoch: 1_743_321_600
        )
        let day1 = TestFixtures.forecastDay(
            date: "2026-03-31",
            dateEpoch: 2,
            hourTemps: [6, 6, 7, 8],
            startEpoch: 1_743_408_000
        )
        let forecast = TestFixtures.forecastResponse(days: [day0, day1])

        let mapped = try WeatherForecastMapper.mapHourlyAndDaily(
            current: current,
            forecast: forecast,
            timeZone: TimeZone(secondsFromGMT: 0) ?? .current
        )

        #expect(mapped.hourly.isEmpty == false)
        #expect(mapped.daily.count == 2)
        #expect(mapped.daily[0].minTemperatureC == 4)
        #expect(mapped.daily[0].maxTemperatureC == 15)
    }

    @Test func mapperThrowsWhenOnlyOneForecastDay() {
        let current = TestFixtures.currentResponse()
        let day0 = TestFixtures.forecastDay(
            date: "2026-03-30",
            dateEpoch: 1,
            hourTemps: [4, 5],
            startEpoch: 1_743_321_600
        )
        let forecast = TestFixtures.forecastResponse(days: [day0])

        do {
            _ = try WeatherForecastMapper.mapHourlyAndDaily(current: current, forecast: forecast)
            Issue.record("Expected insufficientForecastDaysForHourly error")
        } catch let error as WeatherForecastMappingError {
            switch error {
            case .insufficientForecastDaysForHourly:
                #expect(true)
            default:
                Issue.record("Unexpected WeatherForecastMappingError")
            }
        } catch {
            Issue.record("Unexpected error type")
        }
    }

    @Test func mapperBuildsUnknownDailyWhenDayHasNoHours() throws {
        let current = TestFixtures.currentResponse()
        let day0 = WeatherAPIForecastDayDTO(date: "2026-03-30", dateEpoch: 1, hour: [])
        let day1 = TestFixtures.forecastDay(
            date: "2026-03-31",
            dateEpoch: 2,
            hourTemps: [6, 7, 8],
            startEpoch: 1_743_408_000
        )
        let forecast = TestFixtures.forecastResponse(days: [day0, day1])

        let mapped = try WeatherForecastMapper.mapHourlyAndDaily(current: current, forecast: forecast)
        #expect(mapped.daily.count == 2)
        #expect(mapped.daily[0].condition.text == "Unknown")
        #expect(mapped.daily[0].minTemperatureC == 0)
        #expect(mapped.daily[0].maxTemperatureC == 0)
    }
}
