//
//  LoadWeatherUseCase.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

struct LoadedWeather: Sendable {
    enum Source: String, Sendable {
        case network
        case cache
    }

    let source: Source
    let coordinate: ResolvedCoordinate
    let current: WeatherAPICurrentResponse
    let forecast: WeatherForecast
}

protocol LoadWeatherUseCaseProtocol: AnyObject {
    func loadWeather(ignoreCache: Bool) async throws -> LoadedWeather
}

@MainActor
final class LoadWeatherUseCase: LoadWeatherUseCaseProtocol {
    private let locationService: LocationProviding
    private let weatherRepository: WeatherRepositoryProtocol

    init(
        locationService: LocationProviding,
        weatherRepository: WeatherRepositoryProtocol
    ) {
        self.locationService = locationService
        self.weatherRepository = weatherRepository
    }

    func loadWeather(ignoreCache: Bool = false) async throws -> LoadedWeather {
        let coordinate = await locationService.resolveCoordinate()
        let payload = try await weatherRepository.load(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            now: Date(),
            ignoreCache: ignoreCache
        )

        let mapped = try WeatherForecastMapper.mapHourlyAndDaily(
            current: payload.current,
            forecast: payload.forecast,
            now: Date()
        )

        let source: LoadedWeather.Source = payload.source == .cache ? .cache : .network
        return LoadedWeather(source: source, coordinate: coordinate, current: payload.current, forecast: mapped)
    }
}
