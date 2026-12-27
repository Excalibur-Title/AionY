import SwiftUI

struct RecordsView: View {
    @Environment(AppModel.self) private var model
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            List {
                Section("统计") {
                    HStack(spacing: 10) {
                        summaryCard(
                            title: "累计充电",
                            value: String(format: "%.1f kWh", model.totalEnergy),
                            icon: "bolt.fill",
                            tint: .green
                        )
                        summaryCard(
                            title: "累计花费",
                            value: String(format: "¥%.2f", model.totalCost),
                            icon: "yensign.circle.fill",
                            tint: .orange
                        )
                        summaryCard(
                            title: "本月充电",
                            value: String(format: "%.1f kWh", model.monthlyEnergy),
                            icon: "calendar",
                            tint: .blue
                        )
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                }

                Section("充电记录") {
                    if model.records.isEmpty {
                        ContentUnavailableView {
                            Label("暂无充电记录", systemImage: "bolt.car")
                        } description: {
                            Text("点击右上角 + 添加第一条记录")
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(model.records) { record in
                            recordRow(record)
                        }
                        .onDelete(perform: delete)
                    }
                }
            }
            .navigationTitle("记录")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isAdding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("添加充电记录")
                }
            }
            .sheet(isPresented: $isAdding) {
                AddChargingRecordView()
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private func delete(_ offsets: IndexSet) {
        withAnimation {
            model.deleteRecords(at: offsets)
        }
    }

    private func summaryCard(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.tertiarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }

    private func recordRow(_ record: ChargingRecord) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "bolt.fill")
                .foregroundStyle(.green)
                .frame(width: 32, height: 32)
                .background(Color.green.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: "%.1f kWh · ¥%.2f", record.energyKWh, record.costCNY))
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                Text(
                    record.date.formatted(date: .abbreviated, time: .shortened)
                        + (record.note.isEmpty ? "" : " · \(record.note)")
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
    }
}

struct AddChargingRecordView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var energyText = ""
    @State private var costText = ""
    @State private var note = ""

    private var energyValue: Double? {
        Double(energyText.replacingOccurrences(of: ",", with: "."))
    }

    private var costValue: Double? {
        let normalized = costText.trimmingCharacters(in: .whitespaces)
        if normalized.isEmpty { return 0 }
        return Double(normalized.replacingOccurrences(of: ",", with: "."))
    }

    private var isValid: Bool {
        guard let energyValue, let costValue else { return false }
        return energyValue > 0 && costValue >= 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("充电信息") {
                    DatePicker(
                        "时间",
                        selection: $date,
                        in: Date.distantPast...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    TextField("充电量 (kWh)", text: $energyText)
                        .keyboardType(.decimalPad)
                    TextField("费用 (元)", text: $costText)
                        .keyboardType(.decimalPad)
                    TextField("备注（可选）", text: $note)
                }
                Section {
                    Button {
                        guard let energyValue, let costValue else { return }
                        let record = ChargingRecord(
                            date: date,
                            energyKWh: energyValue,
                            costCNY: costValue,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        model.addRecord(record)
                        dismiss()
                    } label: {
                        Text("保存记录")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!isValid)
                }
            }
            .navigationTitle("添加充电记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
    }
}
