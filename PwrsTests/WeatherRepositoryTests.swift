//
//  WeatherRepositoryTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

private actor MockAPIClient: WeatherAPIClientProtocol {
    var currentCallCount = 0
    var forecastCallCount = 0
    var currentResponse = TestFixtures.currentResponse(city: "NetworkCity")
    var forecastResponse = TestFixtures.forecastResponse(
        days: [
            TestFixtures.forecastDay(date: "2026-03-30", dateEpoch: 1, hourTemps: [4, 8], startEpoch: 1),
            TestFixtures.forecastDay(date: "2026-03-31", dateEpoch: 2, hourTemps: [5, 9], startEpoch: 10_000),
        ]
    )

    func fetchCurrent(latitude _: Double, longitude _: Double) async throws -> WeatherAPICurrentResponse {
        currentCallCount += 1
        return currentResponse
    }

    func fetchForecast(latitude _: Double, longitude _: Double, days _: Int) async throws -> WeatherAPIForecastResponse {
        forecastCallCount += 1
        return forecastResponse
    }
}

/// Thread-safe mock: all mutable state is guarded by `NSLock`.
private final class MockCacheRepository: WeatherCacheRepositoryProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var _cached: CachedWeatherPayload?
    private var _saveCallCount = 0
    private var _clearExpiredCallCount = 0

    var cached: CachedWeatherPayload? {
        get { lock.withLock { _cached } }
        set { lock.withLock { _cached = newValue } }
    }
    var saveCallCount: Int { lock.withLock { _saveCallCount } }
    var clearExpiredCallCount: Int { lock.withLock { _clearExpiredCallCount } }

    func load(latitude _: Double, longitude _: Double, now _: Date) throws -> CachedWeatherPayload? {
        lock.withLock { _cached }
    }

    func save(
        current _: WeatherAPICurrentResponse,
        forecast _: WeatherAPIForecastResponse,
        latitude _: Double,
        longitude _: Double,
        now _: Date,
        ttl _: TimeInterval
    ) throws {
        lock.withLock { _saveCallCount += 1 }
    }

    func clearExpired(now _: Date) throws {
        lock.withLock { _clearExpiredCallCount += 1 }
    }
}

struct WeatherRepositoryTests {

    @Test func returnsCacheWhenFreshRecordExists() async throws {
        let api = MockAPIClient()
        let cache = MockCacheRepository()
        cache.cached = CachedWeatherPayload(
            current: TestFixtures.currentResponse(city: "CachedCity"),
            forecast: TestFixtures.forecastResponse(
                days: [
                    TestFixtures.forecastDay(date: "2026-03-30", dateEpoch: 1, hourTemps: [1], startEpoch: 1),
                    TestFixtures.forecastDay(date: "2026-03-31", dateEpoch: 2, hourTemps: [2], startEpoch: 2),
                ]
            ),
            updatedAt: Date(),
            expiresAt: Date().addingTimeInterval(3600)
        )
        let repo = WeatherRepository(apiClient: api, cacheRepository: cache, cacheTTL: 900, forecastDays: 3)

        let payload = try await repo.load(latitude: 55, longitude: 37, now: Date(), ignoreCache: false)
        #expect(payload.source == .cache)
        #expect(payload.current.location.name == "CachedCity")
        #expect(await api.currentCallCount == 0)
        #expect(cache.saveCallCount == 0)
    }

    @Test func fallsBackToNetworkAndSavesWhenCacheMisses() async throws {
        let api = MockAPIClient()
        let cache = MockCacheRepository()
        cache.cached = nil
        let repo = WeatherRepository(apiClient: api, cacheRepository: cache, cacheTTL: 900, forecastDays: 3)

        let payload = try await repo.load(latitude: 55, longitude: 37, now: Date(), ignoreCache: false)
        #expect(payload.source == .network)
        #expect(payload.current.location.name == "NetworkCity")
        #expect(await api.currentCallCount == 1)
        #expect(await api.forecastCallCount == 1)
        #expect(cache.saveCallCount == 1)
        #expect(cache.clearExpiredCallCount == 1)
    }
}
