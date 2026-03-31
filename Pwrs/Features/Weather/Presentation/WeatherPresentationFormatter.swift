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
    func makePresentation(from payload: LoadedWeather) -> WeatherScreenPresentation {
        let source = payload.source == .cache ? "cache" : "network"
        let locationTag = payload.coordinate.usedFallback ? "Moscow (fallback)" : "GPS"

        let title = payload.current.location.name
        let subtitle = String(
            format: "%.1fC, %@\n%@ • %@\nHourly: %d • Days: %d",
            payload.current.current.tempC,
            payload.current.current.condition.text,
            locationTag,
            source,
            payload.forecast.hourly.count,
            payload.forecast.daily.count
        )

        return WeatherScreenPresentation(title: title, subtitle: subtitle)
    }

    func makeErrorMessage(from error: Error) -> String {
        (error as? NetworkError)?.userMessage ?? "Could not load weather. Pull to retry."
    }
}
