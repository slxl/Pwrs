//
//  LocationFallbackTests.swift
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
