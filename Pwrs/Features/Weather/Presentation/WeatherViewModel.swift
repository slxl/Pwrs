//
//  WeatherViewModel.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Combine
import Foundation

@MainActor
final class WeatherViewModel {
    @Published private(set) var state: WeatherScreenState = .idle

    private let loadWeatherUseCase: LoadWeatherUseCaseProtocol
    private let formatter: WeatherPresentationFormatting
    private var loadTask: Task<Void, Never>?

    init(
        loadWeatherUseCase: LoadWeatherUseCaseProtocol,
        formatter: WeatherPresentationFormatting
    ) {
        self.loadWeatherUseCase = loadWeatherUseCase
        self.formatter = formatter
    }

    deinit {
        loadTask?.cancel()
    }

    func load() {
        loadTask?.cancel()
        state = .loading

        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let payload = try await loadWeatherUseCase.loadWeather()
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
}
