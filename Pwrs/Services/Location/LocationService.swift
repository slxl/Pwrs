//
//  LocationService.swift
//  Pwrs
//

import CoreLocation

@MainActor
final class LocationService: NSObject, LocationProviding, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<(CLLocationCoordinate2D, Bool), Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func resolveCoordinate() async -> ResolvedCoordinate {
        let status = manager.authorizationStatus

        let resolvedStatus: CLAuthorizationStatus
        if status == .notDetermined {
            if let existingContinuation = authorizationContinuation {
                existingContinuation.resume(returning: manager.authorizationStatus)
                authorizationContinuation = nil
            }
            resolvedStatus = await withCheckedContinuation { continuation in
                authorizationContinuation = continuation
                manager.requestWhenInUseAuthorization()
            }
        } else {
            resolvedStatus = status
        }

        switch resolvedStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            let (coordinate, usedFallback) = await withCheckedContinuation { continuation in
                locationContinuation = continuation
                manager.requestLocation()
            }
            return ResolvedCoordinate(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                usedFallback: usedFallback
            )
        case .denied, .restricted, .notDetermined:
            return LocationFallback.moscowResolved(permissionDenied: true)
        @unknown default:
            return LocationFallback.moscowResolved(permissionDenied: false)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .notDetermined {
            return
        }
        guard let continuation = authorizationContinuation else { return }
        authorizationContinuation = nil
        continuation.resume(returning: status)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        guard let coordinate = locations.last?.coordinate else {
            continuation.resume(returning: (LocationFallback.moscowCoordinate, true))
            return
        }
        continuation.resume(returning: (coordinate, false))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        _ = error
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        continuation.resume(returning: (LocationFallback.moscowCoordinate, true))
    }
}
