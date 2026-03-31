//
//  HTTPClient.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.

import Foundation

final class HTTPClient: @unchecked Sendable {
    private let session: URLSessionProtocol
    private let retryPolicy: RetryPolicy

    init(session: URLSessionProtocol, retryPolicy: RetryPolicy = .default) {
        self.session = session
        self.retryPolicy = retryPolicy
    }

    convenience init(urlSession: URLSession = .shared, retryPolicy: RetryPolicy = .default) {
        self.init(session: urlSession, retryPolicy: retryPolicy)
    }

    func sendJSON<T: Decodable>(
        _ type: T.Type,
        request: URLRequest,
        decoder: JSONDecoder = JSONDecoder()
    ) async throws -> T {
        for attempt in 0..<retryPolicy.maxAttempts {
            let isLastAttempt = attempt == retryPolicy.maxAttempts - 1
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    if !isLastAttempt {
                        try await Task.sleep(nanoseconds: retryPolicy.delayBeforeRetry(attemptIndex: attempt))
                        continue
                    }
                    throw NetworkError.invalidResponse
                }

                let status = http.statusCode
                if (200..<300).contains(status) {
                    do {
                        return try decoder.decode(T.self, from: data)
                    } catch {
                        throw NetworkError.decoding
                    }
                }

                if RetryEligibility.shouldRetryHTTPStatus(status), !isLastAttempt {
                    try await Task.sleep(nanoseconds: retryPolicy.delayBeforeRetry(attemptIndex: attempt))
                    continue
                }

                throw NetworkError.from(httpStatusCode: status)
            } catch is CancellationError {
                throw NetworkError.cancelled
            } catch let urlError as URLError {
                if urlError.code == .cancelled {
                    throw NetworkError.cancelled
                }
                if RetryEligibility.shouldRetryURLError(urlError.code), !isLastAttempt {
                    try await Task.sleep(nanoseconds: retryPolicy.delayBeforeRetry(attemptIndex: attempt))
                    continue
                }
                throw NetworkError.from(urlError: urlError)
            } catch let networkError as NetworkError {
                throw networkError
            } catch {
                if !isLastAttempt {
                    try await Task.sleep(nanoseconds: retryPolicy.delayBeforeRetry(attemptIndex: attempt))
                    continue
                }
                throw NetworkError.invalidResponse
            }
        }

        throw NetworkError.invalidResponse
    }
}
