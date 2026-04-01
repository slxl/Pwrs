//
//  WeatherViewModelTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

// MARK: - Helpers

/// Polls a condition on the MainActor up to `timeout` seconds, yielding between checks.
/// Avoids brittle `Task.sleep` waits that can flake on CI.
@MainActor
private func awaitCondition(
    timeout: TimeInterval = 2,
    interval: UInt64 = 10_000_000,
    _ condition: @MainActor () -> Bool
) async {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition(), Date() < deadline {
        try? await Task.sleep(nanoseconds: interval)
    }
}

// MARK: - Mocks

@MainActor
private final class MockVMUseCase: LoadWeatherUseCaseProtocol {
    enum MockError: Error { case failed }

    var result: Result<LoadedWeather, Error>
    var loadCallCount = 0

    init(result: Result<LoadedWeather, Error>) {
        self.result = result
    }

    func loadWeather(ignoreCache: Bool = false) async throws -> LoadedWeather {
        loadCallCount += 1
        switch result {
        case .success(let value):
            return value
        case .failure(let error):
            throw error
        }
    }
}

@MainActor
private final class MockVMLocationService: LocationProviding {
    var result: ResolvedCoordinate

    init(result: ResolvedCoordinate) {
        self.result = result
    }

    func resolveCoordinate() async -> ResolvedCoordinate {
        result
    }
}

private struct MockVMFormatter: WeatherPresentationFormatting {
    func makePresentation(from _: LoadedWeather) -> WeatherScreenPresentation {
        WeatherScreenPresentation(
            cityName: "Moscow",
            temperatureText: "8°",
            feelsLikeText: "Feels Like: 7°",
            highLowText: "H:12°  L:5°",
            summaryText: "Cloudy",
            metadataText: "GPS • Live",
            mood: .cloudy,
            hourlyItems: [],
            dailyItems: []
        )
    }

    func makeErrorMessage(from _: Error) -> String {
        "Failed"
    }
}

// MARK: - Tests

struct WeatherViewModelTests {

    @Test @MainActor func loadSuccessSetsLoadedState() async {
        let payload = LoadedWeather(
            source: .network,
            coordinate: TestFixtures.coordinate(),
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )
        let useCase = MockVMUseCase(result: .success(payload))
        let vm = WeatherViewModel(
            loadWeatherUseCase: useCase,
            locationService: MockVMLocationService(result: TestFixtures.coordinate()),
            formatter: MockVMFormatter()
        )

        vm.load()
        await awaitCondition { if case .loaded = vm.state { return true } else { return false } }

        if case .loaded = vm.state {
            #expect(true)
        } else {
            Issue.record("Expected loaded state, got \(vm.state)")
        }
        #expect(useCase.loadCallCount == 1)
    }

    @Test @MainActor func loadFailureSetsFailedState() async {
        let useCase = MockVMUseCase(result: .failure(MockVMUseCase.MockError.failed))
        let vm = WeatherViewModel(
            loadWeatherUseCase: useCase,
            locationService: MockVMLocationService(result: TestFixtures.coordinate()),
            formatter: MockVMFormatter()
        )

        vm.load()
        await awaitCondition { if case .failed = vm.state { return true } else { return false } }

        if case .failed(let message) = vm.state {
            #expect(message == "Failed")
        } else {
            Issue.record("Expected failed state, got \(vm.state)")
        }
        #expect(useCase.loadCallCount == 1)
    }

    @Test @MainActor func refreshReloadsWhenDistanceIsSignificant() async {
        let start = TestFixtures.coordinate(latitude: 55.7558, longitude: 37.6173)
        let payload = LoadedWeather(
            source: .network,
            coordinate: start,
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )
        let useCase = MockVMUseCase(result: .success(payload))
        let location = MockVMLocationService(result: start)
        let vm = WeatherViewModel(loadWeatherUseCase: useCase, locationService: location, formatter: MockVMFormatter())

        vm.load()
        await awaitCondition { if case .loaded = vm.state { return true } else { return false } }

        location.result = TestFixtures.coordinate(latitude: 59.9343, longitude: 30.3351)
        vm.refreshIfLocationChangedSignificantly()
        await awaitCondition { useCase.loadCallCount >= 2 }

        #expect(useCase.loadCallCount == 2)
    }

    @Test @MainActor func refreshSkipsWhenDistanceIsSmall() async {
        let start = TestFixtures.coordinate(latitude: 55.7558, longitude: 37.6173)
        let payload = LoadedWeather(
            source: .network,
            coordinate: start,
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )
        let useCase = MockVMUseCase(result: .success(payload))
        let location = MockVMLocationService(result: start)
        let vm = WeatherViewModel(loadWeatherUseCase: useCase, locationService: location, formatter: MockVMFormatter())

        vm.load()
        await awaitCondition { if case .loaded = vm.state { return true } else { return false } }

        location.result = TestFixtures.coordinate(latitude: 55.7562, longitude: 37.6180)
        vm.refreshIfLocationChangedSignificantly()
        // Give the refresh task enough time to complete (it has a 300ms debounce + location resolve).
        await awaitCondition(timeout: 1) { useCase.loadCallCount >= 2 }

        #expect(useCase.loadCallCount == 1)
    }

    @Test @MainActor func refreshReloadsWhenFallbackStateChanges() async {
        let start = TestFixtures.coordinate(usedFallback: false)
        let payload = LoadedWeather(
            source: .network,
            coordinate: start,
            current: TestFixtures.currentResponse(),
            forecast: TestFixtures.domainForecast()
        )
        let useCase = MockVMUseCase(result: .success(payload))
        let location = MockVMLocationService(result: TestFixtures.coordinate(usedFallback: true, fallbackReason: .permissionDenied))
        let vm = WeatherViewModel(loadWeatherUseCase: useCase, locationService: location, formatter: MockVMFormatter())

        vm.load()
        await awaitCondition { if case .loaded = vm.state { return true } else { return false } }

        vm.refreshIfLocationChangedSignificantly()
        await awaitCondition { useCase.loadCallCount >= 2 }

        #expect(useCase.loadCallCount == 2)
    }
}
