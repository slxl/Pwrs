//
//  WeatherScreenState.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

enum WeatherScreenState: Equatable {
    case idle
    case loading
    case loaded(WeatherScreenPresentation)
    case failed(String)
}
