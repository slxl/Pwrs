//
//  WeatherRepository.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

enum WeatherRepositorySource: Sendable {
    case network
    case cache
}

struct WeatherRepositoryPayload: Sendable {
    let source: WeatherRepositorySource
    let current: WeatherAPICurrentResponse
    let forecast: WeatherAPIForecastResponse
}

protocol WeatherRepositoryProtocol: AnyObject {
    func load(latitude: Double, longitude: Double, now: Date, ignoreCache: Bool) async throws -> WeatherRepositoryPayload
}

final class WeatherRepository: WeatherRepositoryProtocol {
    private let apiClient: WeatherAPIClientProtocol
    private let cacheRepository: WeatherCacheRepositoryProtocol
    private let cacheTTL: TimeInterval
    private let forecastDays: Int

    init(
        apiClient: WeatherAPIClientProtocol,
        cacheRepository: WeatherCacheRepositoryProtocol,
        cacheTTL: TimeInterval,
        forecastDays: Int
    ) {
        self.apiClient = apiClient
        self.cacheRepository = cacheRepository
        self.cacheTTL = cacheTTL
        self.forecastDays = forecastDays
    }

    func load(latitude: Double, longitude: Double, now: Date, ignoreCache: Bool = false) async throws -> WeatherRepositoryPayload {
        try? cacheRepository.clearExpired(now: now)

        if !ignoreCache, let cached = try cacheRepository.load(latitude: latitude, longitude: longitude, now: now) {
            return WeatherRepositoryPayload(
                source: .cache,
                current: cached.current,
                forecast: cached.forecast
            )
        }

        async let currentTask = apiClient.fetchCurrent(latitude: latitude, longitude: longitude)
        async let forecastTask = apiClient.fetchForecast(latitude: latitude, longitude: longitude, days: forecastDays)
        let (current, forecast) = try await (currentTask, forecastTask)

        try? cacheRepository.save(
            current: current,
            forecast: forecast,
            latitude: latitude,
            longitude: longitude,
            now: now,
            ttl: cacheTTL
        )

        return WeatherRepositoryPayload(source: .network, current: current, forecast: forecast)
    }
}
