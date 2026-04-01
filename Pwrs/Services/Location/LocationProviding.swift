//
//  LocationProviding.swift
//  Pwrs
//

import CoreLocation

/// When `usedFallback` is true, explains why the default city coordinates are used.
enum LocationFallbackReason: Sendable, Equatable {
    /// Real GPS coordinate (or permission flow not using fallback).
    case notApplicable
    /// User denied location or set "Never" — simulator/device location is ignored until permission changes.
    case permissionDenied
    /// Permission granted but `requestLocation` failed or returned nothing.
    case locationUnavailable
}

struct ResolvedCoordinate: Sendable {
    let latitude: Double
    let longitude: Double
    /// True when GPS was unavailable or permission denied — coordinate is Moscow.
    let usedFallback: Bool
    let fallbackReason: LocationFallbackReason

    init(latitude: Double, longitude: Double, usedFallback: Bool, fallbackReason: LocationFallbackReason = .notApplicable) {
        self.latitude = latitude
        self.longitude = longitude
        self.usedFallback = usedFallback
        if usedFallback {
            self.fallbackReason = fallbackReason == .notApplicable ? .locationUnavailable : fallbackReason
        } else {
            self.fallbackReason = .notApplicable
        }
    }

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
        moscowResolved(permissionDenied: false)
    }

    static func moscowResolved(permissionDenied: Bool) -> ResolvedCoordinate {
        ResolvedCoordinate(
            latitude: moscowLatitude,
            longitude: moscowLongitude,
            usedFallback: true,
            fallbackReason: permissionDenied ? .permissionDenied : .locationUnavailable
        )
    }
}

@MainActor
protocol LocationProviding: AnyObject {
    func resolveCoordinate() async -> ResolvedCoordinate
}
