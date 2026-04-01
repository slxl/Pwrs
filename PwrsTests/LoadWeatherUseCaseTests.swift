//
//  LoadWeatherUseCaseTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

@MainActor
private final class MockUseCaseLocationService: LocationProviding {
    var coordinate: ResolvedCoordinate

    init(coordinate: ResolvedCoordinate) {
        self.coordinate = coordinate
    }

    func resolveCoordinate() async -> ResolvedCoordinate {
        coordinate
    }
}

private actor MockUseCaseRepository: WeatherRepositoryProtocol {
    var capturedLat: Double?
    var capturedLon: Double?
    var payload: WeatherRepositoryPayload

    init(payload: WeatherRepositoryPayload) {
        self.payload = payload
    }

    func load(latitude: Double, longitude: Double, now _: Date, ignoreCache _: Bool) async throws -> WeatherRepositoryPayload {
        capturedLat = latitude
        capturedLon = longitude
        return payload
    }
}

struct LoadWeatherUseCaseTests {

    @Test @MainActor func useCaseRequestsRepositoryWithResolvedCoordinate() async throws {
        let coordinate = TestFixtures.coordinate(latitude: 40.7128, longitude: -74.0060)
        let location = MockUseCaseLocationService(coordinate: coordinate)
        let repository = MockUseCaseRepository(
            payload: WeatherRepositoryPayload(
                source: .network,
                current: TestFixtures.currentResponse(city: "NY"),
                forecast: TestFixtures.forecastResponse(
                    days: [
                        TestFixtures.forecastDay(date: "2026-03-30", dateEpoch: 1, hourTemps: [3, 4], startEpoch: 1),
                        TestFixtures.forecastDay(date: "2026-03-31", dateEpoch: 2, hourTemps: [5, 6], startEpoch: 10_000),
                    ]
                )
            )
        )
        let useCase = LoadWeatherUseCase(locationService: location, weatherRepository: repository)

        let loaded = try await useCase.loadWeather()

        #expect(await repository.capturedLat == 40.7128)
        #expect(await repository.capturedLon == -74.0060)
        #expect(loaded.coordinate.latitude == 40.7128)
        #expect(loaded.source == .network)
        #expect(loaded.forecast.daily.isEmpty == false)
    }
}
