// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Pacchetto advertising YoHealth (Laica PS700x), come consegnato da CoreBluetooth
/// in `CBAdvertisementDataManufacturerDataKey` (company ID incluso):
///
///     02 A1 09 FF WW WW ZZ ZZ SS FF FF MM CC AA
///
/// WW peso, ZZ impedenza (big-endian), SS stato, MM tipo/precisione, CC checksum.
public struct ScaleFrame: Equatable, Sendable {
    public let weightKg: Double
    /// `nil` finché la bilancia non ha misurato l'impedenza (es. con le scarpe).
    public let impedance: Int?
    public let status: UInt8
    public let mode: UInt8

    public init?(manufacturerData data: Data) {
        let b = [UInt8](data)
        guard b.count == 14,
              b[0] == 0x02, b[1] == 0xA1, b[2] == 0x09, b[3] == 0xFF, b[13] == 0xAA,
              b[0..<12].reduce(0, { $0 &+ $1 }) == b[12]
        else { return nil }

        let rawWeight = Int(b[4]) << 8 | Int(b[5])
        let rawImpedance = Int(b[6]) << 8 | Int(b[7])
        status = b[8]
        mode = b[11]
        // Cifra bassa del modo: 2 = risoluzione 0,01 kg, altrimenti 0,1 kg.
        weightKg = Double(rawWeight) / (mode & 0x0F == 2 ? 100 : 10)
        impedance = (rawImpedance == 0 || rawImpedance == 0xFFFF) ? nil : rawImpedance
    }

    /// Bit 0: sovraccarico, secondo l'app storica.
    public var isOverloaded: Bool { status & 0x01 != 0 }
    /// Bit 1: peso bloccato.
    public var isStable: Bool { status & 0x02 != 0 }
    /// Stabile, con misura dell'impedenza completata (0x86 sulla PS7002).
    public var hasBodyComposition: Bool {
        isStable && !isOverloaded && status & 0x0F != 0x02 && impedance != nil
    }
}
