// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public enum Sex: String, Codable, CaseIterable, Sendable { case male, female }

public struct Profile: Codable, Equatable, Sendable {
    public var sex: Sex
    public var birthDate: Date
    public var heightCm: Double

    public init(sex: Sex, birthDate: Date, heightCm: Double) {
        self.sex = sex
        self.birthDate = birthDate
        self.heightCm = heightCm
    }

    public func age(at date: Date, calendar: Calendar = .current) -> Int {
        max(0, calendar.dateComponents([.year], from: birthDate, to: date).year ?? 0)
    }

    public func bmi(weightKg: Double) -> Double {
        weightKg / pow(heightCm / 100, 2)
    }
}

/// Algoritmo YoHealth `getHealth()` ricostruito in
/// https://github.com/piggei/laica-ps7002-ble-research (licenza MIT).
/// Sono stime, non misure mediche.
public struct BodyMetrics: Codable, Equatable, Sendable {
    public let bodyFatPct: Double
    public let waterPct: Double
    public let musclePct: Double
    public let boneMassKg: Double
    public let visceralFatPct: Double
    public let bodyAge: Int
    public let bmrKcal: Int

    public init(weightKg w: Double, impedance: Int, profile: Profile, date: Date) {
        self.init(weightKg: w, impedance: impedance, heightCm: profile.heightCm,
                  age: profile.age(at: date), sex: profile.sex)
    }

    public init(weightKg w: Double, impedance: Int, heightCm h: Double, age: Int, sex: Sex) {
        let z = Double(impedance), a = Double(age), male = sex == .male
        let bmi = w / pow(h / 100, 2)

        var lean = 0.00067 * h * h + 2.0 + 0.53 * w
        lean -= 0.00095 * z + (male ? 0 : 3.0) + 0.05 * a

        var fat = (w - lean) / w
        if fat < 0.10 { fat += 0.7 * (0.10 - fat) }

        var bone = 0.0077200001 * w + 0.0045 * h + 1.95
        bone -= 0.00636 * a + 0.000232 * z

        let bmr: Double
        if male {
            musclePct = (7.78 * h + 334 - 9.8 * a) / w + 24.4
            bmr = 13.7 * w + 5.0 * h - 6.8 * a + 66
        } else {
            musclePct = (7.74 * h - 318 - 9.8 * a) / w + 24.4
            bmr = 9.6 * w + 1.8 * h - 4.7 * a + 655
            bone *= 0.75
        }

        bodyFatPct = fat * 100
        waterPct = 0.73 * lean / w * 100
        boneMassKg = bone
        visceralFatPct = fat * (male ? 0.45 : 0.20) * 100
        bmrKcal = Int(bmr.rounded())

        switch (age, bmi) {
        case (..<20, _): bodyAge = age
        case (_, let b) where b > 28: bodyAge = age + 15
        case (_, let b) where b > 26: bodyAge = age + 12
        case (_, let b) where b > 25: bodyAge = age + 7
        case (_, let b) where b > 23: bodyAge = age + 4
        case (..<30, _): bodyAge = 18
        case (...44, _): bodyAge = age - 12
        default: bodyAge = age - 16
        }
    }
}
