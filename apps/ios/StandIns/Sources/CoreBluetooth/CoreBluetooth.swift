@_exported import Foundation
@_exported import FoundationGaps

public let CBCentralManagerOptionShowPowerAlertKey = "showPowerAlert"
public final class CBUUID: NSObject, @unchecked Sendable {
    let string: String
    public init(string: String) { self.string = string }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CBUUID)?.string == string }
}
public class CBAttribute: NSObject { public let uuid = CBUUID(string: "") }
public final class CBService: CBAttribute { public var characteristics: [CBCharacteristic]? { nil } }
public final class CBCharacteristic: CBAttribute { public var value: Data? { nil } }
public final class CBPeripheral: NSObject {
    public let identifier = UUID()
    public weak var delegate: (any CBPeripheralDelegate)?
    public var services: [CBService]? { nil }
    public func discoverServices(_ services: [CBUUID]?) {}
    public func discoverCharacteristics(_ characteristics: [CBUUID]?, for service: CBService) {}
    public func setNotifyValue(_ enabled: Bool, for characteristic: CBCharacteristic) {}
}
public enum CBManagerState: Int, Sendable { case unknown, resetting, unsupported, unauthorized, poweredOff, poweredOn }
public protocol CBCentralManagerDelegate: NSObjectProtocol {
    func centralManagerDidUpdateState(_ central: CBCentralManager)
}
public protocol CBPeripheralDelegate: NSObjectProtocol {}
public final class CBCentralManager: NSObject {
    public var state: CBManagerState { .unsupported }
    public var isScanning: Bool { false }
    public init(delegate: (any CBCentralManagerDelegate)?, queue: DispatchQueue?, options: [String: Any]? = nil) {}
    public func scanForPeripherals(withServices services: [CBUUID]?, options: [String: Any]? = nil) {}
    public func stopScan() {}
    public func connect(_ peripheral: CBPeripheral, options: [String: Any]? = nil) {}
    public func cancelPeripheralConnection(_ peripheral: CBPeripheral) {}
    public func retrieveConnectedPeripherals(withServices services: [CBUUID]) -> [CBPeripheral] { [] }
}
