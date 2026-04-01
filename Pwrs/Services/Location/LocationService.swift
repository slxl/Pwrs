//
//  LocationService.swift
//  Pwrs
//

import CoreLocation

@MainActor
final class LocationService: NSObject, LocationProviding, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let authorizationStatusProvider: () -> CLAuthorizationStatus
    private let authorizationRequestHandler: () -> Void
    private let locationRequestHandler: () -> Void

    /// Guards against leaked continuations: only one resolve flow may be active at a time.
    private var isResolving = false
    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<(CLLocationCoordinate2D, Bool), Never>?

    override init() {
        let locationManager = manager
        authorizationStatusProvider = { locationManager.authorizationStatus }
        authorizationRequestHandler = { locationManager.requestWhenInUseAuthorization() }
        locationRequestHandler = { locationManager.requestLocation() }
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    init(
        authorizationStatusProvider: @escaping () -> CLAuthorizationStatus,
        authorizationRequestHandler: @escaping () -> Void,
        locationRequestHandler: @escaping () -> Void
    ) {
        self.authorizationStatusProvider = authorizationStatusProvider
        self.authorizationRequestHandler = authorizationRequestHandler
        self.locationRequestHandler = locationRequestHandler
        super.init()
    }

    func resolveCoordinate() async -> ResolvedCoordinate {
        // Prevent concurrent resolve flows — return fallback if already in progress.
        guard !isResolving else {
            return LocationFallback.moscowResolved(permissionDenied: false)
        }
        isResolving = true
        defer { isResolving = false }

        let status = authorizationStatusProvider()

        let resolvedStatus: CLAuthorizationStatus
        if status == .notDetermined {
            resolvedStatus = await withCheckedContinuation { continuation in
                authorizationContinuation = continuation
                authorizationRequestHandler()
            }
        } else {
            resolvedStatus = status
        }

        switch resolvedStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            let (coordinate, usedFallback) = await withCheckedContinuation { continuation in
                locationContinuation = continuation
                locationRequestHandler()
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

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_: CLLocationManager) {
        handleAuthorizationStatusChange()
    }

    func locationManager(_: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        handleLocationUpdate(locations)
    }

    func locationManager(_: CLLocationManager, didFailWithError _: Error) {
        handleLocationFailure()
    }

    // MARK: - Internal handlers (test-friendly)

    func handleAuthorizationStatusChange() {
        let status = authorizationStatusProvider()
        if status == .notDetermined {
            return
        }
        guard let continuation = authorizationContinuation else { return }
        authorizationContinuation = nil
        continuation.resume(returning: status)
    }

    func handleLocationUpdate(_ locations: [CLLocation]) {
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        guard let coordinate = locations.last?.coordinate else {
            continuation.resume(returning: (LocationFallback.moscowCoordinate, true))
            return
        }
        continuation.resume(returning: (coordinate, false))
    }

    func handleLocationFailure() {
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        continuation.resume(returning: (LocationFallback.moscowCoordinate, true))
    }
}
