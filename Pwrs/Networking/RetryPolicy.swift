//
//  RetryPolicy.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.

import Foundation

/// Total number of attempts including the first try (e.g. 3 → initial + 2 retries).
struct RetryPolicy: Sendable {
    var maxAttempts: Int
    var baseDelayNanoseconds: UInt64
    var multiplier: Double
    var maxDelayNanoseconds: UInt64

    static let `default` = RetryPolicy(
        maxAttempts: 3,
        baseDelayNanoseconds: 100_000_000,
        multiplier: 2.0,
        maxDelayNanoseconds: 2_000_000_000
    )

    /// `attemptIndex` is 0 after the first failure (delay before 2nd attempt).
    func delayBeforeRetry(attemptIndex: Int) -> UInt64 {
        let factor = pow(multiplier, Double(max(0, attemptIndex)))
        let raw = Double(baseDelayNanoseconds) * factor
        return UInt64(min(raw, Double(maxDelayNanoseconds)))
    }
}

enum RetryEligibility: Sendable {
    static func shouldRetryURLError(_ code: URLError.Code) -> Bool {
        switch code {
        case .timedOut,
             .cannotFindHost,
             .cannotConnectToHost,
             .dnsLookupFailed,
             .networkConnectionLost,
             .notConnectedToInternet,
             .internationalRoamingOff,
             .callIsActive,
             .dataNotAllowed,
             .secureConnectionFailed:
            return true
        default:
            return false
        }
    }

    static func shouldRetryHTTPStatus(_ code: Int) -> Bool {
        if code == 408 || code == 429 { return true }
        return (500...599).contains(code)
    }
}
