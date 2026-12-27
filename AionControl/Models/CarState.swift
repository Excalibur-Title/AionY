import Foundation

struct ClimateState: Codable, Equatable {
    var isOn: Bool = false
    var targetTemperature: Double = 24.0
    var fanLevel: Int = 2
}

struct TirePressure: Codable, Equatable {
    var frontLeft: Double = 2.4
    var frontRight: Double = 2.4
    var rearLeft: Double = 2.5
    var rearRight: Double = 2.5
}

struct VehicleStatus: Codable, Equatable {
    var vin: String = "L1N0000000000000"
    var nickname: String = "我的埃安 Y"
    var modelName: String = "AION Y 2021款"
    var batteryPercent: Double = 78
    var rangeKm: Double = 388
    var odometerKm: Double = 23456
    var isLocked: Bool = true
    var climate: ClimateState = ClimateState()
    var isCharging: Bool = false
    var chargePowerKW: Double = 0
    var tires: TirePressure = TirePressure()
    var updatedAt: Date = .now

    var maskedVIN: String {
        guard vin.count > 8 else { return vin }
        return "\(vin.prefix(4))••••••••\(vin.suffix(4))"
    }
}
