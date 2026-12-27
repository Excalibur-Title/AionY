import SwiftUI

struct DashboardView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let error = model.errorMessage {
                        ErrorBanner(message: error, retry: reload)
                    }
                    if let status = model.status {
                        headerCard(status)
                        batteryCard(status)
                        statGrid(status)
                        tireCard(status)
                        Text("数据更新于 \(status.updatedAt.formatted(date: .omitted, time: .shortened))")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    } else {
                        ProgressView("正在读取车辆状态…")
                            .padding(.top, 60)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("车况")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: reload) {
                        if model.isLoadingStatus {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(model.isLoadingStatus)
                    .accessibilityLabel("刷新车况")
                }
            }
            .refreshable { await model.refresh() }
        }
    }

    private func reload() {
        Task { await model.refresh() }
    }

    private func headerCard(_ status: VehicleStatus) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.accentColor.gradient)
                    .frame(width: 56, height: 56)
                Image(systemName: "car.side.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(status.nickname)
                    .font(.headline)
                Text("\(status.modelName) · \(status.maskedVIN)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            if model.settings.providerMode == .demo {
                Text("演示")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15), in: Capsule())
            }
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private func batteryCard(_ status: VehicleStatus) -> some View {
        VStack(spacing: 6) {
            BatteryRing(
                percent: status.batteryPercent,
                rangeKm: status.rangeKm,
                isCharging: status.isCharging
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }

    private func statGrid(_ status: VehicleStatus) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
        ) {
            StatCard(
                title: "车锁",
                value: status.isLocked ? "已上锁" : "已解锁",
                systemImage: status.isLocked ? "lock.fill" : "lock.open.fill",
                tint: status.isLocked ? .green : .orange
            )
            StatCard(
                title: "空调",
                value: status.climate.isOn
                    ? "\(Int(status.climate.targetTemperature))°C · \(status.climate.fanLevel)档"
                    : "已关闭",
                systemImage: "snowflake",
                tint: status.climate.isOn ? .blue : Color.secondary
            )
            StatCard(
                title: "总里程",
                value: "\(Int(status.odometerKm).formatted()) km",
                systemImage: "gauge.with.dots.needle.50percent",
                tint: .indigo
            )
            StatCard(
                title: "充电状态",
                value: status.isCharging
                    ? "充电中 · \(String(format: "%.1f", status.chargePowerKW)) kW"
                    : "未充电",
                systemImage: "bolt.car.fill",
                tint: status.isCharging ? .green : Color.secondary
            )
        }
    }

    private func tireCard(_ status: VehicleStatus) -> some View {
        SectionCard(title: "胎压 (bar)", systemImage: "circle.dotted") {
            HStack {
                tireItem("左前", status.tires.frontLeft)
                Spacer()
                tireItem("右前", status.tires.frontRight)
            }
            Divider()
            HStack {
                tireItem("左后", status.tires.rearLeft)
                Spacer()
                tireItem("右后", status.tires.rearRight)
            }
        }
    }

    private func tireItem(_ title: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(format: "%.1f", value))
                .font(.body.weight(.medium))
                .monospacedDigit()
        }
    }
}
