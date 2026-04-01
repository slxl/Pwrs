//
//  TestFixtures.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
@testable import Pwrs

enum TestFixtures {
    static func coordinate(
        latitude: Double = 55.7558,
        longitude: Double = 37.6173,
        usedFallback: Bool = false,
        fallbackReason: LocationFallbackReason = .notApplicable
    ) -> ResolvedCoordinate {
        ResolvedCoordinate(
            latitude: latitude,
            longitude: longitude,
            usedFallback: usedFallback,
            fallbackReason: fallbackReason
        )
    }

    static func condition(code: Int = 1003, text: String = "Partly cloudy") -> WeatherAPIConditionDTO {
        WeatherAPIConditionDTO(text: text, icon: "", code: code)
    }

    static func currentResponse(
        city: String = "Moscow",
        lastUpdated: String = "2026-03-30 10:00",
        tempC: Double = 8,
        feelsLike: Double? = 7,
        conditionCode: Int = 1003
    ) -> WeatherAPICurrentResponse {
        WeatherAPICurrentResponse(
            location: WeatherAPILocationDTO(
                name: city,
                region: nil,
                country: "Russia",
                lat: 55.7558,
                lon: 37.6173,
                localtime: "2026-03-30 10:00"
            ),
            current: WeatherAPICurrentDTO(
                lastUpdated: lastUpdated,
                tempC: tempC,
                feelslikeC: feelsLike,
                humidity: 70,
                windKph: 5,
                condition: condition(code: conditionCode)
            )
        )
    }

    static func forecastDay(
        date: String,
        dateEpoch: Int,
        hourTemps: [Double],
        startEpoch: Int,
        conditionCode: Int = 1003
    ) -> WeatherAPIForecastDayDTO {
        let hours = hourTemps.enumerated().map { idx, temp in
            WeatherAPIHourDTO(
                timeEpoch: startEpoch + (idx * 3600),
                time: "\(date) \(String(format: "%02d", idx)):00",
                tempC: temp,
                condition: condition(code: conditionCode)
            )
        }
        return WeatherAPIForecastDayDTO(date: date, dateEpoch: dateEpoch, hour: hours)
    }

    static func forecastResponse(days: [WeatherAPIForecastDayDTO]) -> WeatherAPIForecastResponse {
        WeatherAPIForecastResponse(
            location: WeatherAPILocationDTO(
                name: "Moscow",
                region: nil,
                country: "Russia",
                lat: 55.7558,
                lon: 37.6173,
                localtime: "2026-03-30 10:00"
            ),
            current: nil,
            forecast: WeatherAPIForecastBlockDTO(forecastday: days)
        )
    }

    static func domainForecast() -> WeatherForecast {
        WeatherForecast(
            hourly: [
                WeatherHourlyForecast(
                    timeEpoch: 1,
                    timeLabel: "2026-03-30 10:00",
                    temperatureC: 8,
                    condition: WeatherCondition(text: "Partly cloudy", icon: "", code: 1003)
                )
            ],
            daily: [
                WeatherDailyForecast(
                    date: "2026-03-30",
                    dateEpoch: 1,
                    minTemperatureC: 5,
                    maxTemperatureC: 12,
                    condition: WeatherCondition(text: "Partly cloudy", icon: "", code: 1003)
                ),
                WeatherDailyForecast(
                    date: "2026-03-31",
                    dateEpoch: 2,
                    minTemperatureC: 6,
                    maxTemperatureC: 11,
                    condition: WeatherCondition(text: "Partly cloudy", icon: "", code: 1003)
                )
            ]
        )
    }
}
