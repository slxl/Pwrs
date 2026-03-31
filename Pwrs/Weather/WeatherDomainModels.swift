//
//  WeatherDomainModels.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

struct WeatherCondition: Equatable, Sendable {
    let text: String
    let icon: String
    let code: Int
}

struct WeatherHourlyForecast: Equatable, Sendable {
    let timeEpoch: Int
    let timeLabel: String
    let temperatureC: Double
    let condition: WeatherCondition
}

struct WeatherDailyForecast: Equatable, Sendable {
    let date: String
    let dateEpoch: Int
    let minTemperatureC: Double
    let maxTemperatureC: Double
    let condition: WeatherCondition
}

struct WeatherForecast: Equatable, Sendable {
    let hourly: [WeatherHourlyForecast]
    let daily: [WeatherDailyForecast]
}
