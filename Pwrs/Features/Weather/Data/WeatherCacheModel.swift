//
//  WeatherCacheModel.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import SwiftData

@Model
final class WeatherCacheModel {
    @Attribute(.unique) var coordinateKey: String
    var latitude: Double
    var longitude: Double
    var updatedAt: Date
    var expiresAt: Date
    var currentPayload: Data
    var forecastPayload: Data

    init(
        coordinateKey: String,
        latitude: Double,
        longitude: Double,
        updatedAt: Date,
        expiresAt: Date,
        currentPayload: Data,
        forecastPayload: Data
    ) {
        self.coordinateKey = coordinateKey
        self.latitude = latitude
        self.longitude = longitude
        self.updatedAt = updatedAt
        self.expiresAt = expiresAt
        self.currentPayload = currentPayload
        self.forecastPayload = forecastPayload
    }
}
