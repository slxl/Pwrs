//
//  WeatherForecastMapper.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

enum WeatherForecastMappingError: Error {
    case insufficientForecastDaysForHourly
    case missingForecastDay(index: Int)
}

enum WeatherForecastMapper {

    // Forecast requirement:
    // - hourly: today remainder + all of tomorrow
    // - daily: first 3 days from API (including today)
    static func mapHourlyAndDaily(
        current: WeatherAPICurrentResponse,
        forecast: WeatherAPIForecastResponse,
        timeZone: TimeZone = .current
    ) throws -> WeatherForecast {
        let days = forecast.forecast.forecastday
        guard days.count >= 2 else {
            throw WeatherForecastMappingError.insufficientForecastDaysForHourly
        }

        let nowEpoch = WeatherTimeParser.parseLastUpdatedEpoch(lastUpdated: current.current.lastUpdated, timeZone: timeZone) ?? Int.min

        let day0 = try requireForecastDay(days, index: 0)
        let day1 = try requireForecastDay(days, index: 1)

        let hourly = buildHourly(today: day0, tomorrow: day1, nowEpoch: nowEpoch)
        let daily = buildDaily(days: days, startIndex: 0, count: 3)

        return WeatherForecast(hourly: hourly, daily: daily)
    }

    private static func buildHourly(today: WeatherAPIForecastDayDTO, tomorrow: WeatherAPIForecastDayDTO, nowEpoch: Int) -> [WeatherHourlyForecast] {
        let todayHours = today.hour
            .filter { $0.timeEpoch >= nowEpoch }
            .sorted { $0.timeEpoch < $1.timeEpoch }

        let tomorrowHours = tomorrow.hour
            .sorted { $0.timeEpoch < $1.timeEpoch }

        return (todayHours + tomorrowHours).map { hour in
            WeatherHourlyForecast(
                timeEpoch: hour.timeEpoch,
                timeLabel: hour.time,
                temperatureC: hour.tempC,
                condition: WeatherCondition(text: hour.condition.text, icon: hour.condition.icon, code: hour.condition.code)
            )
        }
    }

    private static func buildDaily(days: [WeatherAPIForecastDayDTO], startIndex: Int, count: Int) -> [WeatherDailyForecast] {
        let slice = Array(days.dropFirst(startIndex).prefix(count))
        return slice.map { day in
            let hours = day.hour
            if hours.isEmpty {
                return WeatherDailyForecast(
                    date: day.date,
                    dateEpoch: day.dateEpoch,
                    minTemperatureC: 0,
                    maxTemperatureC: 0,
                    condition: WeatherCondition(text: "Unknown", icon: "", code: 0)
                )
            }

            let temps = hours.map { $0.tempC }
            let minTemp = temps.min() ?? 0
            let maxTemp = temps.max() ?? 0

            let maxHour = hours.first(where: { $0.tempC == maxTemp })

            let conditionDTO = maxHour?.condition ?? hours[0].condition

            return WeatherDailyForecast(
                date: day.date,
                dateEpoch: day.dateEpoch,
                minTemperatureC: minTemp,
                maxTemperatureC: maxTemp,
                condition: WeatherCondition(text: conditionDTO.text, icon: conditionDTO.icon, code: conditionDTO.code)
            )
        }
    }

    private static func requireForecastDay(_ days: [WeatherAPIForecastDayDTO], index: Int) throws -> WeatherAPIForecastDayDTO {
        guard index < days.count else {
            throw WeatherForecastMappingError.missingForecastDay(index: index)
        }
        return days[index]
    }
}
