//
//  WeatherAPIConfiguration.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

struct WeatherAPIConfiguration: Sendable {
    let baseURL: URL
    let apiKey: String

    /// Assignment key; replace via build settings / xcconfig for production.
    static let `default` = WeatherAPIConfiguration(
        baseURL: URL(string: "https://api.weatherapi.com/v1")!,
        apiKey: "fa8b3df74d4042b9aa7135114252304"
    )

    func makeURL(path: String, extraQueryItems: [URLQueryItem]) throws -> URL {
        let trimmed = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let withPath = baseURL.appendingPathComponent(trimmed, isDirectory: false)
        var components = URLComponents(url: withPath, resolvingAgainstBaseURL: false)
        var items = [URLQueryItem(name: "key", value: apiKey)]
        items.append(contentsOf: extraQueryItems)
        components?.queryItems = items
        guard let url = components?.url else {
            throw WeatherAPIConfigurationError.invalidURL
        }
        return url
    }
}

enum WeatherAPIConfigurationError: Error {
    case invalidURL
}
