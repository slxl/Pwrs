//
//  WeatherFeatureConfig.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

enum WeatherFeatureConfig {
    static let cacheTTL: TimeInterval = 60 * 15
    static let forecastDays: Int = 3
    /// Maximum number of hourly items shown in the UI.
    static let hourlyDisplayLimit: Int = 8
    /// Minimum distance (meters) between last loaded coordinate and current resolution to auto-refresh.
    static let locationAutoRefreshDistanceMeters: Double = 5000
}
