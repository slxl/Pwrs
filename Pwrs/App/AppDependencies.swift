//
//  AppDependencies.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import SwiftData
import UIKit

@MainActor
struct AppDependencies {
    let rootViewController: UIViewController

    static func make() -> AppDependencies? {
        let schema = Schema([WeatherCacheModel.self])
        let configuration = ModelConfiguration(schema: schema)
        guard let modelContainer = try? ModelContainer(for: schema, configurations: [configuration]) else {
            return nil
        }

        let locationService = LocationService()
        let apiClient = WeatherAPIClient()
        let cacheRepository = WeatherCacheRepository(modelContainer: modelContainer)
        let weatherRepository = WeatherRepository(
            apiClient: apiClient,
            cacheRepository: cacheRepository,
            cacheTTL: WeatherFeatureConfig.cacheTTL,
            forecastDays: WeatherFeatureConfig.forecastDays
        )

        let useCase = LoadWeatherUseCase(
            locationService: locationService,
            weatherRepository: weatherRepository
        )
        let formatter = WeatherPresentationFormatter()
        let viewModel = WeatherViewModel(
            loadWeatherUseCase: useCase,
            locationService: locationService,
            formatter: formatter
        )
        let rootViewController = WeatherViewController(viewModel: viewModel)

        return AppDependencies(rootViewController: rootViewController)
    }
}
