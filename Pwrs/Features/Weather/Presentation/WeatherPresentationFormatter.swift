//
//  WeatherPresentationFormatter.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

protocol WeatherPresentationFormatting {
    func makePresentation(from payload: LoadedWeather) -> WeatherScreenPresentation
    func makeErrorMessage(from error: Error) -> String
}

struct WeatherPresentationFormatter: WeatherPresentationFormatting {
    private let posixInputFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    private let weekdayFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.dateFormat = "EEE"
        return df
    }()

    func makePresentation(from payload: LoadedWeather) -> WeatherScreenPresentation {
        let current = payload.current.current
        let cityName = payload.current.location.name

        let roundedTemp = Int(current.tempC.rounded())
        let feelsLike = Int((current.feelslikeC ?? current.tempC).rounded())
        let firstDay = payload.forecast.daily.first
        let high = Int((firstDay?.maxTemperatureC ?? current.tempC).rounded())
        let low = Int((firstDay?.minTemperatureC ?? current.tempC).rounded())

        let locationTag: String
        if payload.coordinate.usedFallback {
            switch payload.coordinate.fallbackReason {
            case .permissionDenied:
                locationTag = "Location off (Settings) — default city"
            case .locationUnavailable:
                locationTag = "Approximate location"
            case .notApplicable:
                locationTag = "Default city"
            }
        } else {
            locationTag = "GPS"
        }
        let sourceTag = payload.source == .cache ? "Cache" : "Live"

        let hourlyItems = payload.forecast.hourly.prefix(WeatherFeatureConfig.hourlyDisplayLimit).enumerated().map { idx, hour in
            WeatherHourlyItemPresentation(
                timeText: idx == 0 ? "Now" : compactHour(hour.timeLabel),
                iconName: symbolName(for: hour.condition.code),
                temperatureText: "\(Int(hour.temperatureC.rounded()))°"
            )
        }

        let dailyItems = payload.forecast.daily.prefix(3).enumerated().map { idx, day in
            WeatherDailyItemPresentation(
                dayText: idx == 0 ? "Today" : weekdayLabel(day.date),
                iconName: symbolName(for: day.condition.code),
                lowText: "\(Int(day.minTemperatureC.rounded()))°",
                highText: "\(Int(day.maxTemperatureC.rounded()))°"
            )
        }

        return WeatherScreenPresentation(
            cityName: cityName,
            temperatureText: "\(roundedTemp)°",
            feelsLikeText: "Feels Like: \(feelsLike)°",
            highLowText: "H:\(high)°  L:\(low)°",
            summaryText: current.condition.text,
            metadataText: "\(locationTag) • \(sourceTag)",
            mood: WeatherMood(conditionCode: current.condition.code),
            hourlyItems: Array(hourlyItems),
            dailyItems: Array(dailyItems)
        )
    }

    func makeErrorMessage(from error: Error) -> String {
        (error as? NetworkError)?.userMessage ?? "Could not load weather. Tap Retry."
    }

    private func compactHour(_ raw: String) -> String {
        guard let hhmm = raw.split(separator: " ").last else { return raw }
        return String(hhmm)
    }

    private func weekdayLabel(_ raw: String) -> String {
        guard let date = posixInputFormatter.date(from: raw) else { return raw }
        return weekdayFormatter.string(from: date)
    }

    private func symbolName(for code: Int) -> String {
        switch code {
        case 1000:
            return "sun.max.fill"
        case 1003, 1006, 1009:
            return "cloud.sun.fill"
        case 1030, 1135, 1147:
            return "cloud.fog.fill"
        case 1063, 1150, 1153, 1180, 1183, 1186, 1189, 1240:
            return "cloud.rain.fill"
        case 1066, 1114, 1117, 1210, 1213, 1216, 1219, 1222, 1225, 1255, 1258:
            return "cloud.snow.fill"
        case 1087, 1273, 1276, 1279, 1282:
            return "cloud.bolt.rain.fill"
        default:
            return "cloud.fill"
        }
    }
}
