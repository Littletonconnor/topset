import CoreBluetooth
import Foundation
import Store
import Training
import os

/// Heart rate straight from what the lifter wears, over Bluetooth's standard
/// heart rate service: a chest strap, a Whoop with Broadcast Heart Rate on, or
/// a watch app that broadcasts. A Health workout session only reads devices
/// paired in Settings, and a Whoop never is, so Topset listens itself. One
/// already connected to the phone (the Whoop app keeps its band connected)
/// wins; otherwise the strongest heard in the first seconds, so a stranger's
/// strap across the gym isn't picked; with none heard by then, the first one
/// heard after (a Whoop whose broadcast is turned on mid-walk). Lets go when
/// the run ends.
@MainActor
final class HeartStrap: NSObject {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private static let service = CBUUID(string: "180D")
    private static let measurement = CBUUID(string: "2A37")
    /// Seconds spent listening before picking the strongest strap heard.
    private static let listenFor = 3.0

    private let onBeat: (Double, Date) -> Void
    private var central: CBCentralManager?
    private var strap: CBPeripheral?
    private var heard: [(strap: CBPeripheral, rssi: Int)] = []
    private var picking: Task<Void, Never>?
    /// The listening window passed with nothing heard: take the next one heard.
    private var takeFirst = false

    init(onBeat: @escaping (Double, Date) -> Void) {
        self.onBeat = onBeat
    }

    /// Starts listening once. The first time, iOS asks the lifter to allow Bluetooth.
    func start() {
        guard central == nil else { return }
        central = CBCentralManager(
            delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }

    func stop() {
        picking?.cancel()
        picking = nil
        if let central {
            if central.isScanning { central.stopScan() }
            if let strap { central.cancelPeripheralConnection(strap) }
        }
        strap?.delegate = nil
        strap = nil
        heard = []
        takeFirst = false
        central = nil
    }

    private func connect(_ found: CBPeripheral) {
        guard let central, strap == nil else { return }
        picking?.cancel()
        picking = nil
        if central.isScanning { central.stopScan() }
        strap = found
        found.delegate = self
        central.connect(found)
    }

    /// Listens a few seconds, then takes the strongest strap heard.
    private func listen(_ central: CBCentralManager) {
        heard = []
        takeFirst = false
        central.scanForPeripherals(withServices: [Self.service])
        picking = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.listenFor))
            guard !Task.isCancelled, let self else { return }
            if let best = self.heard.max(by: { $0.rssi < $1.rssi }) {
                self.connect(best.strap)
            } else {
                self.takeFirst = true
            }
        }
    }
}

extension HeartStrap: @MainActor CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            // Bluetooth back on mid-run: the link dropped with it, so ask for the same strap again.
            if let strap {
                central.connect(strap)
            } else if let connected = central.retrieveConnectedPeripherals(withServices: [Self.service]).first {
                connect(connected)
            } else {
                listen(central)
            }
        case .unauthorized:
            Diagnostics.note("heart strap not allowed", area: "health")
        default:
            break
        }
    }

    func centralManager(
        _ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any],
        rssi: NSNumber
    ) {
        guard strap == nil else { return }
        if takeFirst {
            connect(peripheral)
        } else if !heard.contains(where: { $0.strap.identifier == peripheral.identifier }) {
            heard.append((peripheral, rssi.intValue))
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Diagnostics.note("heart strap connected", area: "health")
        peripheral.discoverServices([Self.service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: (any Error)?) {
        if let error {
            Self.log.error("Heart strap failed: \(error.localizedDescription, privacy: .public)")
        }
        Diagnostics.note("heart strap failed to connect", area: "health")
        strap = nil
        listen(central)
    }

    /// A strap out of range for a moment: ask again, and iOS connects when it's back.
    func centralManager(
        _ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?
    ) {
        guard peripheral.identifier == strap?.identifier else { return }
        if let error {
            Self.log.error("Heart strap dropped: \(error.localizedDescription, privacy: .public)")
        }
        central.connect(peripheral)
    }
}

extension HeartStrap: @MainActor CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.service }) else { return }
        peripheral.discoverCharacteristics([Self.measurement], for: service)
    }

    func peripheral(
        _ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: (any Error)?
    ) {
        guard let beat = service.characteristics?.first(where: { $0.uuid == Self.measurement }) else { return }
        peripheral.setNotifyValue(true, for: beat)
    }

    func peripheral(
        _ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?
    ) {
        if let error {
            Self.log.error("Heart strap reading failed: \(error.localizedDescription, privacy: .public)")
            return
        }
        guard let data = characteristic.value, let bpm = HeartRateMeasurement.bpm(Array(data)) else { return }
        onBeat(Double(bpm), .now)
    }
}
