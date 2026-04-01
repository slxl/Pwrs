//
//  WeatherScreenPresentation.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

struct WeatherHourlyItemPresentation: Equatable {
    let timeText: String
    let iconName: String
    let temperatureText: String
}

struct WeatherDailyItemPresentation: Equatable {
    let dayText: String
    let iconName: String
    let lowText: String
    let highText: String
}

struct WeatherScreenPresentation: Equatable {
    let cityName: String
    let temperatureText: String
    let feelsLikeText: String
    let highLowText: String
    let summaryText: String
    let metadataText: String
    let hourlyItems: [WeatherHourlyItemPresentation]
    let dailyItems: [WeatherDailyItemPresentation]
}
