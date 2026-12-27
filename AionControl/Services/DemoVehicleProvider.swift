import Foundation

/// 本地演示数据源：不连接任何外部服务，仅用于验证界面与交互流程。
actor DemoVehicleProvider: VehicleProvider {
    private var status: VehicleStatus

    init(seed: VehicleStatus = VehicleStatus()) {
        self.status = seed
    }

    func fetchStatus() async throws -> VehicleStatus {
        try await Task.sleep(for: .milliseconds(450))
        if status.climate.isOn && !status.isCharging {
            // 演示：空调开启时轻微掉电，仅用于展示状态变化
            status.batteryPercent = max(0, status.batteryPercent - 0.05)
            status.rangeKm = max(0, status.rangeKm - 0.3)
            status.updatedAt = .now
        }
        return status
    }

    func setLocked(_ locked: Bool) async throws -> VehicleStatus {
        try await Task.sleep(for: .milliseconds(600))
        status.isLocked = locked
        status.updatedAt = .now
        return status
    }

    func setClimate(_ climate: ClimateState) async throws -> VehicleStatus {
        try await Task.sleep(for: .milliseconds(600))
        var normalized = climate
        normalized.targetTemperature = min(max(climate.targetTemperature, 16), 32)
        normalized.fanLevel = min(max(climate.fanLevel, 1), 5)
        status.climate = normalized
        status.updatedAt = .now
        return status
    }
}
