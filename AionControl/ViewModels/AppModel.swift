import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AppModel {
    // 持久化状态
    var settings: AppSettings
    var records: [ChargingRecord]

    // 运行时状态
    var status: VehicleStatus?
    var isLoadingStatus = false
    var isSendingCommand = false
    var errorMessage: String?
    var bannerMessage: String?

    @ObservationIgnored private var provider: VehicleProvider

    private static let gatewayTokenAccount = "gateway_token"

    init() {
        let loadedSettings = LocalStore.load(AppSettings.self, from: "settings.json") ?? AppSettings()
        let loadedRecords = LocalStore.load([ChargingRecord].self, from: "records.json") ?? []
        settings = loadedSettings
        records = loadedRecords
        provider = AppModel.makeProvider(
            settings: loadedSettings,
            token: KeychainStore.read(for: AppModel.gatewayTokenAccount)
        )
    }

    // MARK: - Lifecycle

    func bootstrap() async {
        if status == nil {
            var placeholder = VehicleStatus()
            placeholder.nickname = settings.vehicleNickname
            placeholder.modelName = settings.modelName
            if !settings.vin.isEmpty { placeholder.vin = settings.vin }
            status = placeholder
        }
        await refresh()
    }

    func refresh() async {
        guard !isLoadingStatus else { return }
        isLoadingStatus = true
        defer { isLoadingStatus = false }
        do {
            let fresh = try await provider.fetchStatus()
            status = fresh
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Vehicle commands

    func lock() async {
        await performCommand(successMessage: "车辆已上锁") {
            try await provider.setLocked(true)
        }
    }

    func unlock() async {
        await performCommand(successMessage: "车辆已解锁") {
            try await provider.setLocked(false)
        }
    }

    func applyClimate(_ climate: ClimateState) async {
        let message: String
        if climate.isOn {
            message = "空调已开启：\(Int(climate.targetTemperature))°C · \(climate.fanLevel) 档"
        } else {
            message = "空调已关闭"
        }
        await performCommand(successMessage: message) {
            try await provider.setClimate(climate)
        }
    }

    private func performCommand(successMessage: String, _ operation: () async throws -> VehicleStatus) async {
        guard !isSendingCommand else { return }
        isSendingCommand = true
        defer { isSendingCommand = false }
        do {
            status = try await operation()
            errorMessage = nil
            bannerMessage = successMessage
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Settings

    func saveSettings(_ newSettings: AppSettings, token: String) {
        settings = newSettings
        LocalStore.save(newSettings, to: "settings.json")

        if token.isEmpty {
            KeychainStore.delete(account: AppModel.gatewayTokenAccount)
        } else {
            KeychainStore.save(token, for: AppModel.gatewayTokenAccount)
        }

        if newSettings.providerMode == .demo {
            var seed = status ?? VehicleStatus()
            seed.nickname = newSettings.vehicleNickname
            seed.modelName = newSettings.modelName
            if !newSettings.vin.isEmpty { seed.vin = newSettings.vin }
            provider = DemoVehicleProvider(seed: seed)
        } else {
            provider = AppModel.makeProvider(settings: newSettings, token: token)
        }
    }

    // MARK: - Charging records

    func addRecord(_ record: ChargingRecord) {
        records.insert(record, at: 0)
        LocalStore.save(records, to: "records.json")
    }

    func deleteRecords(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        LocalStore.save(records, to: "records.json")
    }

    var totalEnergy: Double {
        records.reduce(0) { $0 + $1.energyKWh }
    }

    var totalCost: Double {
        records.reduce(0) { $0 + $1.costCNY }
    }

    var monthlyEnergy: Double {
        let calendar = Calendar.current
        let now = Date()
        return records
            .filter { calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
            .reduce(0) { $0 + $1.energyKWh }
    }

    // MARK: - Helpers

    private static func makeProvider(settings: AppSettings, token: String) -> VehicleProvider {
        switch settings.providerMode {
        case .demo:
            var seed = VehicleStatus()
            seed.nickname = settings.vehicleNickname
            seed.modelName = settings.modelName
            if !settings.vin.isEmpty { seed.vin = settings.vin }
            return DemoVehicleProvider(seed: seed)
        case .remote:
            let trimmedURL = settings.gatewayBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedVIN = settings.vin.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: trimmedURL),
                  url.scheme?.lowercased() == "https",
                  !trimmedToken.isEmpty,
                  !trimmedVIN.isEmpty else {
                return UnconfiguredProvider()
            }
            return RemoteVehicleProvider(baseURL: url, token: trimmedToken, vin: trimmedVIN)
        }
    }
}
