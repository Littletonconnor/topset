import CoreBluetooth
import Foundation
import Store
import Training
import os

/// Heart rate straight from what the lifter wears, over Bluetooth's standard
/// heart rate service: a Whoop with Broadcast Heart Rate on, a strap, or a
/// watch app that broadcasts. A Health workout session only reads devices
/// paired in Settings, and a Whoop never is, so Topset reads it itself. Only
/// one this iPhone is already connected to (the Whoop app keeps its band
/// connected) is the lifter's own: a broadcast says nothing of whose it is,
/// so Topset never searches for one, which once showed a lifter the heart
/// rate of the friend walking beside them. Lets go when the run ends.
@MainActor
final class HeartStrap: NSObject {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private static let service = CBUUID(string: "180D")
    private static let measurement = CBUUID(string: "2A37")
    /// Between looks for one connected since, such as a Whoop put on mid-walk.
    private static let lookEvery = Duration.seconds(5)

    private let onBeat: (Double, Date) -> Void
    private var central: CBCentralManager?
    private var strap: CBPeripheral?
    private var looking: Task<Void, Never>?

    init(onBeat: @escaping (Double, Date) -> Void) {
        self.onBeat = onBeat
    }

    /// Starts looking once. The first time, iOS asks the lifter to allow Bluetooth.
    func start() {
        guard central == nil else { return }
        central = CBCentralManager(
            delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }

    func stop() {
        looking?.cancel()
        looking = nil
        if let central, let strap { central.cancelPeripheralConnection(strap) }
        strap?.delegate = nil
        strap = nil
        central = nil
    }

    /// Looks for the lifter's own every few seconds until it is found.
    private func look(_ central: CBCentralManager, after delay: Duration = .zero) {
        looking?.cancel()
        looking = Task { [weak self] in
            try? await Task.sleep(for: delay)
            while !Task.isCancelled, self?.takeOwn(central) == false {
                try? await Task.sleep(for: Self.lookEvery)
            }
        }
    }

    /// Takes the one this iPhone is connected to. False when there is none yet.
    private func takeOwn(_ central: CBCentralManager) -> Bool {
        // With Bluetooth off there is nothing to ask; `centralManagerDidUpdateState` looks again once it's on.
        guard strap == nil, central.state == .poweredOn else { return true }
        guard let own = central.retrieveConnectedPeripherals(withServices: [Self.service]).first else { return false }
        strap = own
        own.delegate = self
        central.connect(own)
        return true
    }
}

extension HeartStrap: @MainActor CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            // Bluetooth back on mid-run: the link dropped with it, so ask for the same strap again.
            if let strap {
                central.connect(strap)
            } else {
                look(central)
            }
        case .unauthorized:
            Diagnostics.note("heart strap not allowed", area: "health")
        default:
            break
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
        look(central, after: Self.lookEvery)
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
