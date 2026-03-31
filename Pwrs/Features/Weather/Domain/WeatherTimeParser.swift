//
//  WeatherTimeParser.swift
//  Pwrs
//
//  Created by Slava Khlichkin on 30/03/2026.
//

import Foundation

enum WeatherTimeParser {
    static func parseLastUpdatedEpoch(lastUpdated: String, timeZone: TimeZone) -> Int? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        guard let date = formatter.date(from: lastUpdated) else {
            return nil
        }
        return Int(date.timeIntervalSince1970.rounded())
    }
}
