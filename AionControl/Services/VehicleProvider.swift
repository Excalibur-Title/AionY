import Foundation

protocol VehicleProvider {
    func fetchStatus() async throws -> VehicleStatus
    func setLocked(_ locked: Bool) async throws -> VehicleStatus
    func setClimate(_ climate: ClimateState) async throws -> VehicleStatus
}

enum VehicleProviderError: LocalizedError {
    case notConfigured(String)
    case badResponse(Int, String)
    case transport(String)
    case decoding

    var errorDescription: String? {
        switch self {
        case .notConfigured(let detail):
            return detail
        case .badResponse(let code, let message):
            return "服务返回错误（\(code)）：\(message)"
        case .transport(let detail):
            return "网络请求失败：\(detail)"
        case .decoding:
            return "无法解析网关返回的数据，请检查网关响应格式"
        }
    }
}

/// 未配置授权网关时使用：任何操作都给出明确提示，绝不伪造成功结果。
struct UnconfiguredProvider: VehicleProvider {
    func fetchStatus() async throws -> VehicleStatus {
        throw VehicleProviderError.notConfigured("尚未配置授权网关：请在「设置」填写 HTTPS 网关地址、访问令牌和 VIN")
    }

    func setLocked(_ locked: Bool) async throws -> VehicleStatus {
        throw VehicleProviderError.notConfigured("尚未配置授权网关，无法下发车控指令")
    }

    func setClimate(_ climate: ClimateState) async throws -> VehicleStatus {
        throw VehicleProviderError.notConfigured("尚未配置授权网关，无法下发车控指令")
    }
}
