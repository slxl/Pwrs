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
    // - daily: first 3 days from the API response
    static func mapHourlyAndDaily(
        current: WeatherAPICurrentResponse,
        forecast: WeatherAPIForecastResponse,
        timeZone: TimeZone = .current
    ) throws -> WeatherForecast {
        let days = forecast.forecast.forecastday
        guard days.count >= 2 else {
            throw WeatherForecastMappingError.insufficientForecastDaysForHourly
        }

        let nowEpoch = nowEpochFromCurrent(current: current, timeZone: timeZone)

        let day0 = try requireForecastDay(days, index: 0)
        let day1 = try requireForecastDay(days, index: 1)

        let hourly = buildHourly(today: day0, tomorrow: day1, nowEpoch: nowEpoch)
        let daily = buildDaily(days: days, count: 3)

        return WeatherForecast(hourly: hourly, daily: daily)
    }

    private static func nowEpochFromCurrent(current: WeatherAPICurrentResponse, timeZone: TimeZone) -> Int {
        // `last_updated` has no timezone offset. We parse it as a local time in the provided timeZone.
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"

        guard let date = formatter.date(from: current.current.lastUpdated) else {
            // If parsing fails, better to return a value that effectively includes all today hours.
            return Int.min
        }
        return Int(date.timeIntervalSince1970.rounded())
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

    private static func buildDaily(days: [WeatherAPIForecastDayDTO], count: Int) -> [WeatherDailyForecast] {
        let slice = Array(days.prefix(count))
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
