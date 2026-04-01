//
//  WeatherCacheRepository.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import SwiftData

struct CachedWeatherPayload: Sendable {
    let current: WeatherAPICurrentResponse
    let forecast: WeatherAPIForecastResponse
    let updatedAt: Date
    let expiresAt: Date
}

protocol WeatherCacheRepositoryProtocol: Sendable {
    func load(latitude: Double, longitude: Double, now: Date) throws -> CachedWeatherPayload?
    func save(
        current: WeatherAPICurrentResponse,
        forecast: WeatherAPIForecastResponse,
        latitude: Double,
        longitude: Double,
        now: Date,
        ttl: TimeInterval
    ) throws
    func clearExpired(now: Date) throws
}

/// `@unchecked Sendable`: `JSONEncoder`/`JSONDecoder` are not formally Sendable,
/// but they are only used inside synchronous methods that create a fresh `ModelContext` per call,
/// so there is no shared mutable state across threads.
final class WeatherCacheRepository: WeatherCacheRepositoryProtocol, @unchecked Sendable {
    private let modelContainer: ModelContainer
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func load(latitude: Double, longitude: Double, now: Date = Date()) throws -> CachedWeatherPayload? {
        let key = Self.coordinateKey(latitude: latitude, longitude: longitude)
        let context = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<WeatherCacheModel>(predicate: #Predicate { item in
            item.coordinateKey == key
        })

        guard let record = try context.fetch(descriptor).first else {
            return nil
        }

        guard record.expiresAt > now else {
            context.delete(record)
            try context.save()
            return nil
        }

        let current = try decoder.decode(WeatherAPICurrentResponse.self, from: record.currentPayload)
        let forecast = try decoder.decode(WeatherAPIForecastResponse.self, from: record.forecastPayload)

        return CachedWeatherPayload(
            current: current,
            forecast: forecast,
            updatedAt: record.updatedAt,
            expiresAt: record.expiresAt
        )
    }

    func save(
        current: WeatherAPICurrentResponse,
        forecast: WeatherAPIForecastResponse,
        latitude: Double,
        longitude: Double,
        now: Date = Date(),
        ttl: TimeInterval
    ) throws {
        let key = Self.coordinateKey(latitude: latitude, longitude: longitude)
        let context = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<WeatherCacheModel>(predicate: #Predicate { item in
            item.coordinateKey == key
        })

        let expiresAt = now.addingTimeInterval(ttl)
        let currentPayload = try encoder.encode(current)
        let forecastPayload = try encoder.encode(forecast)

        if let existing = try context.fetch(descriptor).first {
            existing.updatedAt = now
            existing.expiresAt = expiresAt
            existing.currentPayload = currentPayload
            existing.forecastPayload = forecastPayload
        } else {
            let item = WeatherCacheModel(
                coordinateKey: key,
                latitude: latitude,
                longitude: longitude,
                updatedAt: now,
                expiresAt: expiresAt,
                currentPayload: currentPayload,
                forecastPayload: forecastPayload
            )
            context.insert(item)
        }

        try context.save()
    }

    func clearExpired(now: Date = Date()) throws {
        let context = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<WeatherCacheModel>(predicate: #Predicate { item in
            item.expiresAt <= now
        })
        let expired = try context.fetch(descriptor)
        for item in expired {
            context.delete(item)
        }
        if !expired.isEmpty {
            try context.save()
        }
    }

    private static func coordinateKey(latitude: Double, longitude: Double) -> String {
        String(format: "%.4f,%.4f", latitude, longitude)
    }
}
