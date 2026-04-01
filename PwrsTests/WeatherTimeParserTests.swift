//
//  WeatherTimeParserTests.swift
//  PwrsTests
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation
import Testing
@testable import Pwrs

struct WeatherTimeParserTests {

    @Test func parserReturnsEpochForValidDate() {
        let tz = TimeZone(secondsFromGMT: 0) ?? .current
        let epoch = WeatherTimeParser.parseLastUpdatedEpoch(lastUpdated: "2026-03-30 10:00", timeZone: tz)
        #expect(epoch != nil)
    }

    @Test func parserReturnsNilForInvalidDate() {
        let tz = TimeZone(secondsFromGMT: 0) ?? .current
        let epoch = WeatherTimeParser.parseLastUpdatedEpoch(lastUpdated: "bad-date", timeZone: tz)
        #expect(epoch == nil)
    }
}
