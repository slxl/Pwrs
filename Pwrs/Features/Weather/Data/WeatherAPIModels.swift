//
//  WeatherAPIModels.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

// MARK: - Shared

struct WeatherAPILocationDTO: Codable, Equatable, Sendable {
    let name: String
    let region: String?
    let country: String
    let lat: Double
    let lon: Double
    let localtime: String
}

struct WeatherAPIConditionDTO: Codable, Equatable, Sendable {
    let text: String
    let icon: String
    let code: Int
}

// MARK: - Current

struct WeatherAPICurrentDTO: Codable, Equatable, Sendable {
    let lastUpdated: String
    let tempC: Double
    let feelslikeC: Double?
    let humidity: Int?
    let windKph: Double?
    let condition: WeatherAPIConditionDTO

    enum CodingKeys: String, CodingKey {
        case lastUpdated = "last_updated"
        case tempC = "temp_c"
        case feelslikeC = "feelslike_c"
        case humidity
        case windKph = "wind_kph"
        case condition
    }
}

struct WeatherAPICurrentResponse: Codable, Equatable, Sendable {
    let location: WeatherAPILocationDTO
    let current: WeatherAPICurrentDTO
}

// MARK: - Forecast

struct WeatherAPIForecastResponse: Codable, Equatable, Sendable {
    let location: WeatherAPILocationDTO
    let current: WeatherAPICurrentDTO?
    let forecast: WeatherAPIForecastBlockDTO
}

struct WeatherAPIForecastBlockDTO: Codable, Equatable, Sendable {
    let forecastday: [WeatherAPIForecastDayDTO]
}

struct WeatherAPIForecastDayDTO: Codable, Equatable, Sendable {
    let date: String
    let dateEpoch: Int
    let hour: [WeatherAPIHourDTO]

    enum CodingKeys: String, CodingKey {
        case date
        case dateEpoch = "date_epoch"
        case hour
    }
}

struct WeatherAPIHourDTO: Codable, Equatable, Sendable {
    let timeEpoch: Int
    let time: String
    let tempC: Double
    let condition: WeatherAPIConditionDTO

    enum CodingKeys: String, CodingKey {
        case timeEpoch = "time_epoch"
        case time
        case tempC = "temp_c"
        case condition
    }
}
