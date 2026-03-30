//
//  LocationProviding.swift
//  Pwrs
//

import CoreLocation

struct ResolvedCoordinate: Sendable {
    let latitude: Double
    let longitude: Double
    /// True when GPS was unavailable or permission denied — coordinate is Moscow.
    let usedFallback: Bool

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum LocationFallback {
    static let moscowLatitude = 55.7558
    static let moscowLongitude = 37.6173

    static var moscowCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: moscowLatitude, longitude: moscowLongitude)
    }

    static var moscowResolved: ResolvedCoordinate {
        ResolvedCoordinate(
            latitude: moscowLatitude,
            longitude: moscowLongitude,
            usedFallback: true
        )
    }
}

@MainActor
protocol LocationProviding: AnyObject {
    func resolveCoordinate() async -> ResolvedCoordinate
}
