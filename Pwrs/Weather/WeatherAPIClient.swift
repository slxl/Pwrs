//
//  WeatherAPIClient.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

protocol WeatherAPIClientProtocol: Sendable {
    func fetchCurrent(latitude: Double, longitude: Double) async throws -> WeatherAPICurrentResponse
    func fetchForecast(latitude: Double, longitude: Double, days: Int) async throws -> WeatherAPIForecastResponse
}

final class WeatherAPIClient: WeatherAPIClientProtocol, @unchecked Sendable {
    private let httpClient: HTTPClient
    private let configuration: WeatherAPIConfiguration

    init(httpClient: HTTPClient, configuration: WeatherAPIConfiguration = .default) {
        self.httpClient = httpClient
        self.configuration = configuration
    }

    convenience init(urlSession: URLSession = .shared, configuration: WeatherAPIConfiguration = .default) {
        self.init(httpClient: HTTPClient(urlSession: urlSession), configuration: configuration)
    }

    func fetchCurrent(latitude: Double, longitude: Double) async throws -> WeatherAPICurrentResponse {
        let url = try configuration.makeURL(
            path: "current.json",
            extraQueryItems: [URLQueryItem(name: "q", value: coordinateQuery(latitude: latitude, longitude: longitude))]
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        return try await httpClient.sendJSON(WeatherAPICurrentResponse.self, request: request)
    }

    func fetchForecast(latitude: Double, longitude: Double, days: Int) async throws -> WeatherAPIForecastResponse {
        let url = try configuration.makeURL(
            path: "forecast.json",
            extraQueryItems: [
                URLQueryItem(name: "q", value: coordinateQuery(latitude: latitude, longitude: longitude)),
                URLQueryItem(name: "days", value: String(days)),
            ]
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        return try await httpClient.sendJSON(WeatherAPIForecastResponse.self, request: request)
    }

    private func coordinateQuery(latitude: Double, longitude: Double) -> String {
        String(format: "%.6f,%.6f", latitude, longitude)
    }
}
