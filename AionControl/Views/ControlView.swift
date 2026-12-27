import SwiftUI

struct ControlView: View {
    @Environment(AppModel.self) private var model

    @State private var climateDraft = ClimateState()
    @State private var pendingAction: PendingAction?

    private enum PendingAction: String, Identifiable {
        case lock
        case unlock

        var id: String { rawValue }

        var title: String {
            switch self {
            case .lock: return "确认上锁车辆？"
            case .unlock: return "确认解锁车辆？"
            }
        }

        var message: String {
            switch self {
            case .lock: return "将远程锁定车门。"
            case .unlock: return "解锁后车辆可被打开，请确认车辆周围环境安全。"
            }
        }

        var actionTitle: String {
            switch self {
            case .lock: return "上锁"
            case .unlock: return "解锁"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let error = model.errorMessage {
                        ErrorBanner(message: error, retry: reload)
                    }
                    if let status = model.status {
                        lockCard(status)
                        climateCard(status)
                    } else {
                        ProgressView("正在读取车辆状态…")
                            .padding(.top, 60)
                    }
                    safetyNote
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("车控")
            .animation(.snappy, value: model.bannerMessage)
            .overlay(alignment: .top) {
                if let banner = model.bannerMessage {
                    BannerView(message: banner)
                        .padding(.top, 8)
                        .onTapGesture {
                            withAnimation { model.bannerMessage = nil }
                        }
                        .task(id: banner) {
                            try? await Task.sleep(for: .seconds(2.4))
                            if model.bannerMessage == banner {
                                withAnimation { model.bannerMessage = nil }
                            }
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onAppear {
                if let status = model.status {
                    climateDraft = status.climate
                }
            }
            .onChange(of: model.status) { _, newStatus in
                if let newStatus {
                    climateDraft = newStatus.climate
                }
            }
            .confirmationDialog(
                pendingAction?.title ?? "",
                isPresented: Binding(
                    get: { pendingAction != nil },
                    set: { if !$0 { pendingAction = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingAction
            ) { action in
                Button(action.actionTitle, role: action == .unlock ? .destructive : nil) {
                    pendingAction = nil
                    switch action {
                    case .lock:
                        Task { await model.lock() }
                    case .unlock:
                        Task { await model.unlock() }
                    }
                }
                Button("取消", role: .cancel) {
                    pendingAction = nil
                }
            } message: { action in
                Text(action.message)
            }
        }
    }

    private func reload() {
        Task { await model.refresh() }
    }

    // MARK: - 车锁

    private func lockCard(_ status: VehicleStatus) -> some View {
        SectionCard(title: "车锁", systemImage: "lock.fill") {
            HStack(spacing: 12) {
                Image(systemName: status.isLocked ? "lock.fill" : "lock.open.fill")
                    .font(.title2)
                    .foregroundStyle(status.isLocked ? .green : .orange)
                    .frame(width: 44, height: 44)
                    .background(
                        (status.isLocked ? Color.green : Color.orange).opacity(0.15),
                        in: Circle()
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(status.isLocked ? "车辆已上锁" : "车辆已解锁")
                        .font(.headline)
                    Text("远程指令下发后通常需要数秒生效")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 12) {
                Button {
                    pendingAction = .lock
                } label: {
                    Label("锁车", systemImage: "lock.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(model.isSendingCommand || status.isLocked)

                Button {
                    pendingAction = .unlock
                } label: {
                    Label("开锁", systemImage: "lock.open.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                .disabled(model.isSendingCommand || !status.isLocked)
            }
            .controlSize(.large)
            .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - 空调

    private func climateCard(_ status: VehicleStatus) -> some View {
        SectionCard(title: "空调", systemImage: "snowflake") {
            Toggle(isOn: $climateDraft.isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("远程空调")
                        .font(.headline)
                    Text("请确保车辆处于联网信号良好的位置")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.blue)

            if climateDraft.isOn {
                Divider()
                temperatureRow
                Divider()
                fanRow
            }

            if climateDraft.isOn || status.climate.isOn {
                Button {
                    var climate = climateDraft
                    climate.targetTemperature = min(max((climate.targetTemperature * 2).rounded() / 2, 16), 32)
                    climate.fanLevel = min(max(climate.fanLevel, 1), 5)
                    Task { await model.applyClimate(climate) }
                } label: {
                    HStack(spacing: 8) {
                        Spacer()
                        if model.isSendingCommand {
                            ProgressView()
                                .tint(.white)
                            Text("指令下发中…")
                        } else {
                            Text(climateDraft.isOn ? "应用空调设置" : "关闭空调")
                        }
                        Spacer()
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(climateDraft.isOn ? Color.accentColor : Color.gray)
                .disabled(model.isSendingCommand)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: climateDraft.isOn)
    }

    private var temperatureRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("目标温度")
                    .font(.subheadline.weight(.medium))
                Text("范围 16°C – 32°C")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            HStack(spacing: 14) {
                Button {
                    climateDraft.targetTemperature = max(16, climateDraft.targetTemperature - 0.5)
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.accentColor)
                        .opacity(climateDraft.targetTemperature <= 16 ? 0.3 : 1)
                }
                .buttonStyle(.plain)
                .disabled(climateDraft.targetTemperature <= 16)
                .accessibilityLabel("降低温度")

                Text(String(format: "%.1f°C", climateDraft.targetTemperature))
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .frame(minWidth: 84)

                Button {
                    climateDraft.targetTemperature = min(32, climateDraft.targetTemperature + 0.5)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.accentColor)
                        .opacity(climateDraft.targetTemperature >= 32 ? 0.3 : 1)
                }
                .buttonStyle(.plain)
                .disabled(climateDraft.targetTemperature >= 32)
                .accessibilityLabel("升高温度")
            }
        }
    }

    private var fanRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("风速")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(climateDraft.fanLevel) 档")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Picker("风速", selection: $climateDraft.fanLevel) {
                ForEach(1...5, id: \.self) { level in
                    Text("\(level)").tag(level)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var safetyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
            Text("当前数据源：\(model.settings.providerMode.title)。演示模式不会连接真实车辆；接入授权网关后，锁车、开锁、空调指令才会下发到实车。请在车辆周围安全、网络稳定的环境下操作。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }
}
