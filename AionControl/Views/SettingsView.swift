import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    @State private var draft = AppSettings()
    @State private var token = ""
    @State private var didLoad = false
    @State private var showSavedAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("数据源", selection: $draft.providerMode) {
                        ForEach(AppSettings.ProviderMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("数据源")
                } footer: {
                    Text(
                        draft.providerMode == .demo
                            ? "演示模式使用本地模拟数据，不会连接任何服务器，也不会控制真实车辆。"
                            : "通过你自建或官方授权的合规网关转发请求；访问令牌保存在系统钥匙串中。"
                    )
                }

                if draft.providerMode == .remote {
                    Section("授权网关") {
                        TextField("网关地址（https://…）", text: $draft.gatewayBaseURL)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField("访问令牌", text: $token)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        TextField("车辆 VIN", text: $draft.vin)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                    }
                }

                Section("车辆资料") {
                    TextField("车辆昵称", text: $draft.vehicleNickname)
                    TextField("车型", text: $draft.modelName)
                }

                Section {
                    Button {
                        save()
                    } label: {
                        Text("保存并重新连接")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSave)
                }

                Section("说明") {
                    LabeledContent("版本", value: "1.0.0")
                    Text("本应用提供车况展示、充电记录与车控界面框架。真实的锁车、开锁、空调控制需接入广汽埃安官方授权的接口或你自建的合规网关；请勿填入通过抓包获取的私有接口或凭据。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .onAppear(perform: load)
            .alert("已保存", isPresented: $showSavedAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text("数据源已更新，正在重新读取车辆状态。")
            }
        }
    }

    private var canSave: Bool {
        switch draft.providerMode {
        case .demo:
            return true
        case .remote:
            let url = draft.gatewayBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedVIN = draft.vin.trimmingCharacters(in: .whitespacesAndNewlines)
            return url.lowercased().hasPrefix("https://")
                && !trimmedToken.isEmpty
                && !trimmedVIN.isEmpty
        }
    }

    private func load() {
        guard !didLoad else { return }
        draft = model.settings
        token = KeychainStore.read(for: "gateway_token")
        didLoad = true
    }

    private func save() {
        var trimmed = draft
        trimmed.gatewayBaseURL = trimmed.gatewayBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        trimmed.vin = trimmed.vin.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        trimmed.vehicleNickname = trimmed.vehicleNickname.trimmingCharacters(in: .whitespacesAndNewlines)
        trimmed.modelName = trimmed.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.vehicleNickname.isEmpty { trimmed.vehicleNickname = "我的埃安 Y" }
        if trimmed.modelName.isEmpty { trimmed.modelName = "AION Y 2021款" }
        let trimmedToken = token.trimmingCharacters(in: .whitespacesAndNewlines)

        model.saveSettings(trimmed, token: trimmedToken)
        draft = trimmed
        token = trimmedToken
        showSavedAlert = true

        Task { await model.refresh() }
    }
}
