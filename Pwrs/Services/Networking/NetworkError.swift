//
//  NetworkError.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.

import Foundation

enum NetworkError: Error, Equatable {
    case noConnection
    case timeout
    case cancelled
    case invalidResponse
    /// 4xx except cases handled as retryable at HTTP layer (408/429 retried before surfacing).
    case clientError(statusCode: Int)
    /// 5xx after retries exhausted.
    case serverError(statusCode: Int)
    case decoding

    static func from(httpStatusCode code: Int) -> NetworkError {
        if (400..<500).contains(code) {
            return .clientError(statusCode: code)
        }
        if (500..<600).contains(code) {
            return .serverError(statusCode: code)
        }
        return .invalidResponse
    }

    static func from(urlError: URLError) -> NetworkError {
        switch urlError.code {
        case .cancelled:
            return .cancelled
        case .timedOut:
            return .timeout
        case .notConnectedToInternet,
             .networkConnectionLost,
             .cannotConnectToHost,
             .dnsLookupFailed,
             .internationalRoamingOff,
             .callIsActive,
             .dataNotAllowed:
            return .noConnection
        default:
            return .noConnection
        }
    }
}

extension NetworkError {
    var userMessage: String {
        switch self {
        case .invalidResponse:
            return "Invalid server response. Pull to retry."
        case .clientError(let code):
            return "Request failed (\(code)). Pull to retry."
        case .serverError(let code):
            return "Server error (\(code)). Pull to retry."
        case .decoding:
            return "Unable to parse weather data. Pull to retry."
        case .noConnection:
            return "No internet connection. Pull to retry."
        case .timeout:
            return "Request timed out. Pull to retry."
        case .cancelled:
            return "Request cancelled. Pull to retry."
        }
    }
}
