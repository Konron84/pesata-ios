// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreBluetooth
import ScaleCore

/// Ascolta passivamente gli advertising della bilancia: nessuna connessione né pairing.
final class ScaleScanner: NSObject, CBCentralManagerDelegate {
    struct Packet {
        let data: Data
        let frame: ScaleFrame?
        let name: String?
        let services: [String]
        var connectable: Bool?
        /// Altri campi dell'advertising, solo per la diagnostica.
        var otherFields = ""
        let rssi: Int
        let date: Date
    }

    var onState: ((CBManagerState) -> Void)?
    var onPacket: ((Packet) -> Void)?

    /// Registrazione avviata a mano dalla diagnostica: comprende anche le bilance non riconosciute.
    var capture: CaptureLog?

    private var central: CBCentralManager?
    private var wantsScan = false

    /// Il primo avvio crea il manager, e quindi fa comparire la richiesta di permesso.
    func start() {
        wantsScan = true
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main)
        } else {
            scanIfReady()
        }
    }

    func stop() {
        wantsScan = false
        if central?.state == .poweredOn { central?.stopScan() }
    }

    private func scanIfReady() {
        guard wantsScan, let central, central.state == .poweredOn else { return }
        // I duplicati servono: lo stesso dispositivo aggiorna il peso nell'advertising.
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onState?(central.state)
        scanIfReady()
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData adv: [String: Any], rssi: NSNumber) {
        if capture != nil {
            let serviceData = adv[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data] ?? [:]
            capture?.add(device: peripheral.identifier,
                         name: adv[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name,
                         manufacturerData: adv[CBAdvertisementDataManufacturerDataKey] as? Data,
                         serviceData: Dictionary(uniqueKeysWithValues: serviceData.map { ($0.key.uuidString, $0.value) }),
                         services: (adv[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []).map(\.uuidString),
                         connectable: adv[CBAdvertisementDataIsConnectable] as? Bool, rssi: rssi.intValue, at: .now)
        }
        guard let data = adv[CBAdvertisementDataManufacturerDataKey] as? Data else { return }
        let name = adv[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name
        // Tiene anche i formati sconosciuti della stessa famiglia, per la diagnostica.
        guard data.starts(with: [0x02, 0xA1]) || name == "YoHealth" else { return }
        let services = (adv[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []).map(\.uuidString)
        let known = [CBAdvertisementDataManufacturerDataKey, CBAdvertisementDataLocalNameKey,
                     CBAdvertisementDataServiceUUIDsKey, CBAdvertisementDataIsConnectable]
        let others = adv.filter { !known.contains($0.key) && !$0.key.contains("Timestamp") }
            .map { "\($0.key)=\($0.value)".replacingOccurrences(of: "\n", with: " ") }.sorted().joined(separator: "; ")
        onPacket?(Packet(data: data, frame: ScaleFrame(manufacturerData: data), name: name,
                         services: services, connectable: adv[CBAdvertisementDataIsConnectable] as? Bool,
                         otherFields: others, rssi: rssi.intValue, date: .now))
    }
}
