//
//  LocationServicePermissionFlowTests.swift
//  PwrsTests
//

import CoreLocation
import Testing
@testable import Pwrs

struct LocationServicePermissionFlowTests {

    @Test @MainActor func pendingPermissionResumesAfterAllowAndLoadsLocation() async {
        var status: CLAuthorizationStatus = .notDetermined
        var didRequestAuthorization = false
        var didRequestLocation = false
        let service = LocationService(
            authorizationStatusProvider: { status },
            authorizationRequestHandler: { didRequestAuthorization = true },
            locationRequestHandler: { didRequestLocation = true }
        )

        var finished = false
        let task = Task<ResolvedCoordinate, Never> {
            let resolved = await service.resolveCoordinate()
            finished = true
            return resolved
        }

        await Task.yield()
        #expect(didRequestAuthorization == true)
        #expect(finished == false)

        service.locationManagerDidChangeAuthorization(CLLocationManager())
        await Task.yield()
        #expect(finished == false)
        #expect(didRequestLocation == false)

        status = .authorizedWhenInUse
        service.locationManagerDidChangeAuthorization(CLLocationManager())
        #expect(didRequestLocation == true)

        let location = CLLocation(latitude: 51.5072, longitude: -0.1276)
        service.locationManager(CLLocationManager(), didUpdateLocations: [location])
        let resolved = await task.value

        #expect(resolved.usedFallback == false)
        #expect(resolved.latitude == 51.5072)
        #expect(resolved.longitude == -0.1276)
    }

    @Test @MainActor func pendingPermissionResumesAfterDenyAndReturnsFallback() async {
        var status: CLAuthorizationStatus = .notDetermined
        let service = LocationService(
            authorizationStatusProvider: { status },
            authorizationRequestHandler: {},
            locationRequestHandler: {}
        )

        let task = Task<ResolvedCoordinate, Never> {
            await service.resolveCoordinate()
        }

        await Task.yield()
        status = .denied
        service.locationManagerDidChangeAuthorization(CLLocationManager())
        let resolved = await task.value

        #expect(resolved.usedFallback == true)
        #expect(resolved.fallbackReason == .permissionDenied)
    }
}
