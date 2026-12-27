import Foundation

/// 通过你自建或官方授权的合规网关转发车控请求（不直接连接任何厂商私有接口）。
///
/// 约定接口：
///   GET  {base}/v1/vehicles/{vin}/status
///   POST {base}/v1/vehicles/{vin}/lock     {"locked": true}
///   POST {base}/v1/vehicles/{vin}/climate  {"isOn": true, "targetTemperature": 24, "fanLevel": 2}
///
/// 所有请求携带 `Authorization: Bearer <token>`；
/// 响应统一返回 VehicleStatus JSON（updatedAt 使用 ISO 8601，如 "2026-12-27T09:00:00Z"）。
struct RemoteVehicleProvider: VehicleProvider {
    let baseURL: URL
    let token: String
    let vin: String

    func fetchStatus() async throws -> VehicleStatus {
        try await send(makeRequest(path: "status", method: "GET"))
    }

    func setLocked(_ locked: Bool) async throws -> VehicleStatus {
        struct LockPayload: Encodable { let locked: Bool }
        let body = try JSONEncoder().encode(LockPayload(locked: locked))
        return try await send(makeRequest(path: "lock", method: "POST", body: body))
    }

    func setClimate(_ climate: ClimateState) async throws -> VehicleStatus {
        struct ClimatePayload: Encodable {
            let isOn: Bool
            let targetTemperature: Double
            let fanLevel: Int
        }
        let payload = ClimatePayload(
            isOn: climate.isOn,
            targetTemperature: climate.targetTemperature,
            fanLevel: climate.fanLevel
        )
        let body = try JSONEncoder().encode(payload)
        return try await send(makeRequest(path: "climate", method: "POST", body: body))
    }

    private func makeRequest(path: String, method: String, body: Data? = nil) -> URLRequest {
        let url = baseURL
            .appendingPathComponent("v1")
            .appendingPathComponent("vehicles")
            .appendingPathComponent(vin)
            .appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 15
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return request
    }

    private func send(_ request: URLRequest) async throws -> VehicleStatus {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw VehicleProviderError.transport(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw VehicleProviderError.transport("无效的服务响应")
        }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw VehicleProviderError.badResponse(
                http.statusCode,
                text.isEmpty ? "未知错误" : String(text.prefix(200))
            )
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = RemoteVehicleProvider.isoWithFraction.date(from: text)
                ?? RemoteVehicleProvider.isoPlain.date(from: text) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "无效的 ISO 8601 时间：\(text)"
            )
        }
        do {
            return try decoder.decode(VehicleStatus.self, from: data)
        } catch {
            throw VehicleProviderError.decoding
        }
    }

    private static let isoWithFraction: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let isoPlain: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}
