//
//  URLSessionProtocol.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.

import Foundation

protocol URLSessionProtocol: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: URLSessionProtocol {}
