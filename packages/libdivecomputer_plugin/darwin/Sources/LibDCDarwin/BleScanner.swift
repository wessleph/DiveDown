// Derived from Submersion (https://github.com/submersion-app/submersion), commit e78a87cb, GPL-3.0. Modified for DiveDown.

import CoreBluetooth
import Foundation

/// Scans for BLE dive computers using CoreBluetooth and matches discovered
/// peripherals against libdivecomputer's descriptor database.
class BleScanner: NSObject, CBCentralManagerDelegate {
    private var centralManager: CBCentralManager?
    private var isScanning = false
    private var seenIdentifiers = Set<UUID>()
    private let queue = DispatchQueue(label: "com.submersion.ble-scanner", qos: .userInitiated)

    var onDeviceDiscovered: ((DiscoveredDevice) -> Void)?
    var onComplete: (() -> Void)?

    private static func isAsciiLetter(_ scalar: UnicodeScalar) -> Bool {
        return (scalar.value >= 65 && scalar.value <= 90) ||
            (scalar.value >= 97 && scalar.value <= 122)
    }

    private static func isAsciiDigit(_ scalar: UnicodeScalar) -> Bool {
        return scalar.value >= 48 && scalar.value <= 57
    }

    private static func isNameSeparator(_ scalar: UnicodeScalar) -> Bool {
        return scalar.value == 32 || scalar.value == 45 || scalar.value == 95
    }

    private static func asciiUpper(_ scalar: UnicodeScalar) -> UInt32 {
        if scalar.value >= 97 && scalar.value <= 122 {
            return scalar.value - 32
        }
        return scalar.value
    }

    /// Pelagic BLE names are typically two letters + serial digits (e.g. FH025918).
    private static func parsePelagicModelCode(from name: String) -> UInt32? {
        let scalars = Array(name.unicodeScalars)
        guard scalars.count >= 8 else { return nil }
        let s0 = scalars[0]
        let s1 = scalars[1]
        guard isAsciiLetter(s0), isAsciiLetter(s1) else { return nil }

        var digits = 0
        for scalar in scalars.dropFirst(2) {
            if isAsciiDigit(scalar) {
                digits += 1
                continue
            }
            if isNameSeparator(scalar) {
                continue
            }
            return nil
        }
        guard digits >= 6 else { return nil }

        let c0 = asciiUpper(s0)
        let c1 = asciiUpper(s1)
        return (c0 << 8) | c1
    }

    func start() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.seenIdentifiers.removeAll()
            self.centralManager = CBCentralManager(delegate: self, queue: self.queue)
        }
    }

    /// `reportCompletion` is false when the host stops or replaces the scan:
    /// Dart marks a scan it stopped as finished itself, and a report from one
    /// arrives after the next scan began, where it reads as that scan ending.
    ///
    /// Holds the scanner until the block has run: the host drops its
    /// reference right after calling this, and a weak capture let the scanner
    /// go first, so `stopScan()` was never called.
    func stop(reportCompletion: Bool = true) {
        queue.async {
            if self.isScanning {
                self.centralManager?.stopScan()
                self.isScanning = false
            }
            if reportCompletion {
                self.onComplete?()
            }
        }
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            NativeLogger.d("BleScanner", category: "BLE", "Starting BLE scan")
            central.scanForPeripherals(
                withServices: nil,
                options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
            )
            isScanning = true
            // DiveDown (T81): a Suunto watch paired with this phone stays
            // connected to iOS even with the Suunto app closed, and then does
            // not advertise. Ask iOS for it; a scan alone never finds it.
            for peripheral in central.retrieveConnectedPeripherals(
                withServices: [BleCharacteristicSelector.suuntoServiceUUID]) {
                NativeLogger.i("BleScanner", category: "BLE",
                    "Suunto watch already connected to the phone")
                report(peripheral, localName: nil)
            }
        case .poweredOff, .unauthorized, .unsupported:
            isScanning = false
            NativeLogger.w("BleScanner", category: "BLE",
                "Scan unavailable (state=\(central.state.rawValue))")
            onComplete?()
        default:
            break
        }
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        report(peripheral,
               localName: advertisementData[CBAdvertisementDataLocalNameKey] as? String)
    }

    /// Matches one peripheral by name and passes it on once.
    private func report(_ peripheral: CBPeripheral, localName: String?) {
        guard !seenIdentifiers.contains(peripheral.identifier) else { return }
        guard var name = peripheral.name ?? localName else {
            return
        }

        var info = libdc_descriptor_info_t()
        var matched: Int32 = 0

        // For Pelagic serial-style names, prefer exact model lookup first.
        if let modelCode = Self.parsePelagicModelCode(from: name) {
            matched = libdc_descriptor_lookup_model(UInt32(LIBDC_TRANSPORT_BLE), modelCode, &info)
            if matched != 0 {
                NativeLogger.d("BleScanner", category: "BLE",
                    "Model-code matched \(name) as 0x\(String(format: "%04x", modelCode))")
            }
        }

        if matched == 0 {
            matched = name.withCString { namePtr -> Int32 in
                libdc_descriptor_match(namePtr, UInt32(LIBDC_TRANSPORT_BLE), &info)
            }
        }

        // DiveDown (T81): iOS keeps the name of a watch the phone already
        // knows; what the watch advertises now may be the one we recognise.
        if matched == 0, let localName, localName != name {
            matched = localName.withCString { namePtr -> Int32 in
                libdc_descriptor_match(namePtr, UInt32(LIBDC_TRANSPORT_BLE), &info)
            }
            if matched != 0 { name = localName }
        }

        guard matched != 0 else {
            // DiveDown: show known unsupported computers greyed out
            // (same list as UnsupportedComputers.kt).
            if let product = Self.unsupportedProduct(name) {
                seenIdentifiers.insert(peripheral.identifier)
                onDeviceDiscovered?(DiscoveredDevice(
                    vendor: "Suunto",
                    product: product,
                    model: -1,
                    address: peripheral.identifier.uuidString,
                    name: name,
                    transport: .ble
                ))
                return
            }
            NativeLogger.d("BleScanner", category: "BLE",
                "Unmatched peripheral \(peripheral.identifier.uuidString) (\(name))")
            return
        }
        seenIdentifiers.insert(peripheral.identifier)
        NativeLogger.d("BleScanner", category: "BLE",
            "Matched peripheral \(peripheral.identifier.uuidString) (\(name))"
                + " -> \(String(cString: info.vendor)) \(String(cString: info.product))"
                + " (\(info.model))")

        let device = DiscoveredDevice(
            vendor: String(cString: info.vendor),
            product: String(cString: info.product),
            model: Int64(info.model),
            address: peripheral.identifier.uuidString,
            name: name,
            transport: .ble
        )

        onDeviceDiscovered?(device)
    }

    /// A Suunto Ocean was also seen as "S19 hhhh LE" (libdc_wrapper.c, T48.5).
    /// "Suunto Ocean ..." is matched by the driver since T81; this name stays
    /// greyed out until a real watch shows whether it can be downloaded.
    static func isSuuntoOceanName(_ lowercased: String) -> Bool {
        let parts = lowercased.split(separator: " ", omittingEmptySubsequences: false)
        return parts.count == 3 && parts[0] == "s19" && parts[2] == "le"
            && parts[1].count == 4 && parts[1].allSatisfy(\.isHexDigit)
    }

    // DiveDown: dive computers libdivecomputer cannot read (ui-spec §5.6).
    static func unsupportedProduct(_ advertisedName: String) -> String? {
        let name = advertisedName.trimmingCharacters(in: .whitespaces).lowercased()
        if isSuuntoOceanName(name) { return "Ocean" }
        for product in ["Ocean", "Nautic"] {
            let p = product.lowercased()
            if name == p || name == "suunto \(p)" || name.hasPrefix("suunto \(p) ") {
                return product
            }
        }
        return nil
    }
}
