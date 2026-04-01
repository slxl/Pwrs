//
//  WeatherViewModel.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Combine
import CoreLocation
import Foundation

@MainActor
final class WeatherViewModel {
    @Published private(set) var state: WeatherScreenState = .idle

    private let loadWeatherUseCase: LoadWeatherUseCaseProtocol
    private let locationService: LocationProviding
    private let formatter: WeatherPresentationFormatting
    private var loadTask: Task<Void, Never>?
    private var locationRefreshTask: Task<Void, Never>?
    private var lastCoordinateAtSuccessfulLoad: ResolvedCoordinate?

    init(
        loadWeatherUseCase: LoadWeatherUseCaseProtocol,
        locationService: LocationProviding,
        formatter: WeatherPresentationFormatting
    ) {
        self.loadWeatherUseCase = loadWeatherUseCase
        self.locationService = locationService
        self.formatter = formatter
    }

    deinit {
        loadTask?.cancel()
        locationRefreshTask?.cancel()
    }

    func load(ignoreCache: Bool = false) {
        loadTask?.cancel()
        state = .loading

        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let payload = try await loadWeatherUseCase.loadWeather(ignoreCache: ignoreCache)
                lastCoordinateAtSuccessfulLoad = payload.coordinate
                state = .loaded(formatter.makePresentation(from: payload))
            } catch is CancellationError {
                // Ignore cancelled in-flight requests when a newer load starts.
            } catch {
                state = .failed(formatter.makeErrorMessage(from: error))
            }
        }
    }

    func retry() {
        load()
    }

    /// Unconditional refresh triggered by pull-to-refresh — always bypasses cache.
    func forceRefresh() {
        load(ignoreCache: true)
    }

    /// Call when the app returns to foreground (or view reappears) to reload if the user moved enough.
    func refreshIfLocationChangedSignificantly() {
        locationRefreshTask?.cancel()
        locationRefreshTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self, !Task.isCancelled else { return }
            await self.performLocationRefreshIfNeeded()
        }
    }

    private func performLocationRefreshIfNeeded() async {
        if case .loading = state { return }
        guard case .loaded = state else { return }
        guard let last = lastCoordinateAtSuccessfulLoad else { return }

        let new = await locationService.resolveCoordinate()
        let lastLocation = CLLocation(latitude: last.latitude, longitude: last.longitude)
        let newLocation = CLLocation(latitude: new.latitude, longitude: new.longitude)
        let distance = lastLocation.distance(from: newLocation)
        let fallbackChanged = last.usedFallback != new.usedFallback
        let movedEnough = distance > WeatherFeatureConfig.locationAutoRefreshDistanceMeters
        if movedEnough || fallbackChanged {
            load()
        }
    }
}
