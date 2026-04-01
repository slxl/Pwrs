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

/// Represents a visual weather "mood" derived from the dominant condition code.
/// Used to pick background gradients and tint colors.
enum WeatherMood: Equatable {
    case clear
    case cloudy
    case rainy
    case snowy
    case stormy
    case foggy

    init(conditionCode: Int) {
        switch conditionCode {
        case 1000:
            self = .clear
        case 1003, 1006, 1009:
            self = .cloudy
        case 1030, 1135, 1147:
            self = .foggy
        case 1063, 1150, 1153, 1180, 1183, 1186, 1189, 1192, 1195, 1240, 1243, 1246:
            self = .rainy
        case 1066, 1114, 1117, 1210, 1213, 1216, 1219, 1222, 1225, 1255, 1258, 1261, 1264:
            self = .snowy
        case 1087, 1273, 1276, 1279, 1282:
            self = .stormy
        default:
            self = .cloudy
        }
    }
}

struct WeatherScreenPresentation: Equatable {
    let cityName: String
    let temperatureText: String
    let feelsLikeText: String
    let highLowText: String
    let summaryText: String
    let metadataText: String
    let mood: WeatherMood
    let hourlyItems: [WeatherHourlyItemPresentation]
    let dailyItems: [WeatherDailyItemPresentation]
}
