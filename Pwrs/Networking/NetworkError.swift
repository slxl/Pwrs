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
