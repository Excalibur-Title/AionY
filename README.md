# 埃安快控（AionControl）— iOS SwiftUI 基础工程

面向 iPhone 的车况展示与车控界面框架，Xcode 工程已配置好（iOS 17.0+，iPhone 竖屏）。

## 功能

- **车况**：剩余电量环形进度、续航、总里程、车锁状态、空调状态、充电状态、四轮胎压；下拉刷新。
- **车控**：
  - 锁车 / 开锁（开锁、上锁均弹出二次确认，避免误触）
  - 远程空调：开关、目标温度 16–32°C（0.5°C 步进）、风速 1–5 档，一键下发
- **记录**：充电记录增删、累计充电量 / 累计花费 / 本月充电统计（本地 JSON 持久化）
- **设置**：数据源切换（演示模式 / 授权网关）、车辆昵称与车型、VIN；访问令牌存系统钥匙串

## 快速开始（Mac 上）

1. 把整个 `AionControl` 文件夹拷到 Mac。
2. 用 Xcode 15 或更高版本打开 `AionControl.xcodeproj`。
3. 选中 `AionControl` target → **Signing & Capabilities**：
   - 勾选 *Automatically manage signing*，选择你的 Team；
   - 把 Bundle Identifier 从 `com.eason.aioncontrol` 改成你自己的唯一值（如 `com.<你的名字>.aioncontrol`）。
4. iPhone 用数据线连接 Mac 并在手机上点「信任」，Xcode 顶部选择该设备，点 **Run (⌘R)**。
5. 如需导出 `.ipa`：付费开发者账号用 *Product → Archive → Distribute App → Ad Hoc / Development* 导出；免费 Apple ID 直接 Run 到设备即可（7 天有效，到期重签）。

> 部署目标为 iOS 17.0；若需支持更老系统，把 `IPHONEOS_DEPLOYMENT_TARGET` 调低并替换 `@Observable` / `ContentUnavailableView` 等 iOS 17 API。

## 没有 Mac：GitHub Actions 云端编译 IPA（Windows 也能做）

> 更细的分步教程（含注册仓库、Sideloadly 安装、常见报错对照表）见 [`GUIDE-build-ipa-without-mac.md`](GUIDE-build-ipa-without-mac.md)。

工程内置 `.github/workflows/build-ipa.yml`，会在 GitHub 提供的 macOS 云机器上编译并打包出**未签名 ipa**。全程在 Windows 上操作即可。

1. **建仓库**：在 GitHub 新建一个仓库（Public 免费且 Actions 时长不计费；Private 也行，每月有免费额度）。
2. **上传工程**：把本 `AionControl` 文件夹里的**全部内容**放到仓库根目录（保证仓库根目录直接能看到 `project.yml` 和 `AionControl.xcodeproj`）。Web 上传或 GitHub Desktop 都可以。
3. **运行工作流**：打开仓库 → **Actions** → 左侧选 **Build unsigned IPA** → 右侧 **Run workflow** → 选分支后点绿色按钮。
4. **下载产物**：约 2–4 分钟跑完后点进这次运行 → 页面底部 **Artifacts** → 下载 `AionControl-unsigned-ipa.zip`，解压得到 `AionControl-unsigned.ipa`。
5. **Windows 上签名安装**：用 [Sideloadly](https://sideloadly.io/)（或 AltStore）导入这个 ipa，输入你的 Apple ID 重签名并直接装到插着数据线的 iPhone：
   - 免费 Apple ID 签出的 App 有效期为 **7 天**，过期需要用同一流程重签；
   - 首次安装后，在 iPhone 上「设置 → 通用 → VPN 与设备管理」里信任你的开发者证书；
   - Windows 上需要先装好 iTunes（或 Apple Devices）组件，Sideloadly 依赖它连接手机。

> 说明：云端编译只能产出**未签名** ipa（签名证书和私钥只属于你的 Apple 账号，不会放在仓库里）。未签名 ipa 无法直接安装，必须经过第 5 步用你的 Apple ID 重签。如果编译报错，去这次运行的日志里看 `xcodebuild` 报错段落，把那段发回来即可修。

### 工程文件损坏时的兜底

仓库附带 `project.yml`，可安装 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 后重新生成工程：

```bash
brew install xcodegen
cd AionControl
xcodegen generate
```

## 两种数据源

### 1. 演示模式（默认）

本地模拟数据源 `DemoVehicleProvider`，不发起任何网络请求，用于验证界面与交互。开锁 / 锁车 / 空调操作只在本地状态生效，**不会控制真实车辆**；开启空调时电量会缓慢轻微下降，用于展示状态变化。

### 2. 授权网关模式

`RemoteVehicleProvider` 只通过 **HTTPS** 调用你自建或官方授权的合规网关，约定如下（所有请求带 `Authorization: Bearer <token>`）：

| 操作 | 方法与路径 | 请求体 |
|---|---|---|
| 读取车况 | `GET {base}/v1/vehicles/{vin}/status` | 无 |
| 上锁 / 解锁 | `POST {base}/v1/vehicles/{vin}/lock` | `{"locked": true}`（`false` 为解锁） |
| 空调控制 | `POST {base}/v1/vehicles/{vin}/climate` | `{"isOn": true, "targetTemperature": 24.0, "fanLevel": 2}` |

成功响应统一返回 `VehicleStatus` JSON（HTTP 2xx）：

```json
{
  "vin": "L1N0000000000000",
  "nickname": "我的埃安 Y",
  "modelName": "AION Y 2021款",
  "batteryPercent": 78.0,
  "rangeKm": 388.0,
  "odometerKm": 23456.0,
  "isLocked": true,
  "climate": { "isOn": false, "targetTemperature": 24.0, "fanLevel": 2 },
  "isCharging": false,
  "chargePowerKW": 0.0,
  "tires": { "frontLeft": 2.4, "frontRight": 2.4, "rearLeft": 2.5, "rearRight": 2.5 },
  "updatedAt": "2026-12-27T09:00:00Z"
}
```

- `updatedAt` 使用 ISO 8601（带或不带毫秒均支持，如 `2026-12-27T09:00:00Z` / `2026-12-27T09:00:00.000Z`）。
- 非 2xx 时把错误信息放在响应体文本里，App 会直接展示（最多 200 字符）。
- 在 App 的「设置」页切到「授权网关」，填写网关地址、访问令牌、VIN 并保存即可。

> **合规与安全**：本工程**不包含**任何广汽埃安私有接口、抓包得到的签名算法或账号密码登录逻辑。接入实车控制必须通过广汽埃安官方授权接口或你自建的合规网关；请勿填入通过逆向获得的私有接口或凭据。解锁 / 空调等远程指令涉及车辆安全，请在车辆周围安全、网络稳定时操作。

## 目录结构

```
AionControl/
├── .github/workflows/build-ipa.yml # GitHub Actions 云端编译未签名 ipa
├── AionControl.xcodeproj/          # Xcode 工程（已配置 scheme）
├── project.yml                     # XcodeGen 备用配置
└── AionControl/
    ├── AionControlApp.swift        # @main 入口
    ├── Models/
    │   ├── CarState.swift          # VehicleStatus / ClimateState / TirePressure
    │   └── ChargingRecord.swift    # 充电记录模型
    ├── Services/
    │   ├── VehicleProvider.swift   # 数据源协议、错误类型、未配置占位实现
    │   ├── DemoVehicleProvider.swift
    │   ├── RemoteVehicleProvider.swift
    │   └── LocalStore.swift        # 本地 JSON 存储 + 钥匙串封装
    ├── ViewModels/
    │   └── AppModel.swift          # @Observable 全局状态与指令下发
    ├── Views/
    │   ├── RootView.swift          # 四栏 TabView
    │   ├── DashboardView.swift     # 车况
    │   ├── ControlView.swift       # 车控（锁车 / 开锁 / 空调）
    │   ├── RecordsView.swift       # 充电记录
    │   └── SettingsView.swift      # 数据源与网关设置
    ├── Components/
    │   └── UIComponents.swift      # 卡片、电量环、提示条等
    └── Assets.xcassets/            # 应用图标与强调色
```

## 后续扩展点

- 接入官方授权接口时，只需实现 `VehicleProvider` 协议（或直接复用 `RemoteVehicleProvider` 的网关协议），界面层无需改动。
- 新增远程指令：在 `VehicleProvider` 增加方法 → `AppModel` 增加对应命令 → 在 `ControlView` 加按钮即可。
