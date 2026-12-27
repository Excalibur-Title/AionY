import Foundation

struct ChargingRecord: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date = .now
    var energyKWh: Double
    var costCNY: Double
    var note: String = ""
}
