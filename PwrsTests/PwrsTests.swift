//
//  PwrsTests.swift
//  PwrsTests
//

import Testing
@testable import Pwrs

struct LocationFallbackTests {

    @Test func moscowCoordinateMatchesAssignment() {
        #expect(LocationFallback.moscowLatitude == 55.7558)
        #expect(LocationFallback.moscowLongitude == 37.6173)
        let resolved = LocationFallback.moscowResolved
        #expect(resolved.usedFallback == true)
        #expect(resolved.fallbackReason == .locationUnavailable)
        #expect(resolved.latitude == LocationFallback.moscowLatitude)
        #expect(resolved.longitude == LocationFallback.moscowLongitude)
    }
}

@MainActor
final class MockLocationService: LocationProviding {
    var result: ResolvedCoordinate = LocationFallback.moscowResolved

    func resolveCoordinate() async -> ResolvedCoordinate {
        result
    }
}

struct LocationProvidingTests {

    @Test @MainActor func mockReturnsConfiguredCoordinate() async {
        let mock = MockLocationService()
        mock.result = ResolvedCoordinate(latitude: 40.7128, longitude: -74.0060, usedFallback: false)
        let resolved = await mock.resolveCoordinate()
        #expect(resolved.latitude == 40.7128)
        #expect(resolved.longitude == -74.0060)
        #expect(resolved.usedFallback == false)
    }
}
