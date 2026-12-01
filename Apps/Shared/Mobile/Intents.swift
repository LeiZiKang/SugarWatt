import AppIntents
import WidgetKit
import KangChargeCore
import KangChargeUI

enum PortChoice: Int, AppEnum {
    case a = 1, c1, c2, c3, c4

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Port"
    static let caseDisplayRepresentations: [PortChoice: DisplayRepresentation] = [
        .a: "USB-A", .c1: "C1", .c2: "C2", .c3: "C3", .c4: "C4",
    ]
}

enum StrategyChoice: Int, AppEnum {
    case smart = 0, sleep = 1, smallAppliance = 6, performance = 7, c1Only = 8

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Charging Mode"
    static let caseDisplayRepresentations: [StrategyChoice: DisplayRepresentation] = [
        .smart: DisplayRepresentation(
            title: "Smart",
            synonyms: ["自由流", "智能", "智能模式", "Fast"]
        ),
        .sleep: DisplayRepresentation(
            title: "Sleep",
            synonyms: ["睡眠充", "睡眠", "睡眠模式", "夜间模式"]
        ),
        .smallAppliance: DisplayRepresentation(
            title: "Small Appliance",
            synonyms: ["小家电", "小家电模式", "低功率", "Low Draw"]
        ),
        .performance: DisplayRepresentation(
            title: "Performance",
            synonyms: ["无线损", "性能模式", "高性能", "High Performance"]
        ),
        .c1Only: DisplayRepresentation(
            title: "C1 Only",
            synonyms: ["独享 C1", "仅 C1", "单口 C1", "Single Port"]
        ),
    ]

    var strategy: ChargingStrategy { ChargingStrategy(rawValue: rawValue) ?? .fast }
}

struct SetPortIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn Charger Port On or Off"
    static let description = IntentDescription("Turns one port of your charger on or off.")

    @Parameter(title: "Port") var port: PortChoice
    @Parameter(title: "On", default: true) var isOn: Bool

    init() {}

    init(port: Int, isOn: Bool) {
        self.port = PortChoice(rawValue: port) ?? .c1
        self.isOn = isOn
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Turn \(\.$port) \(\.$isOn)")
    }

    func perform() async throws -> some IntentResult {
        if !isOn {
            // Siri / Shortcuts can fire by accident; cutting power is immediate, so ask first.
            let confirmed = try await $isOn.requestConfirmation(
                for: false,
                dialog: "Turn off this port? Anything plugged into it loses power immediately."
            )
            guard confirmed else { return .result() }
        }
        try await PortToggleIntent.apply(port: port.rawValue, on: isOn)
        return .result()
    }
}

/// Widget-button variant of `SetPortIntent`: the tap itself is the confirmation, so no dialog.
/// Hidden from Shortcuts and Siri.
struct PortToggleIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Charger Port"
    static let isDiscoverable = false

    @Parameter(title: "Port") var port: PortChoice
    @Parameter(title: "On") var isOn: Bool

    init() {}

    init(port: Int, isOn: Bool) {
        self.port = PortChoice(rawValue: port) ?? .c1
        self.isOn = isOn
    }

    func perform() async throws -> some IntentResult {
        try await Self.apply(port: port.rawValue, on: isOn)
        return .result()
    }

    static func apply(port: Int, on: Bool) async throws {
        try await ChargerSource.setPort(port, on: on)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh Charger Status"
    static let description = IntentDescription("Fetches the latest readings from your charger.")

    func perform() async throws -> some IntentResult {
        _ = try? await ChargerSource.fetch()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct SetModeIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Charging Mode"
    static let description = IntentDescription("Switches your charger to another charging mode.")

    @Parameter(title: "Mode") var mode: StrategyChoice

    init() {}

    init(mode: StrategyChoice) {
        self.mode = mode
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Switch charging mode to \(\.$mode)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await ChargerSource.setStrategy(mode.strategy)
        WidgetCenter.shared.reloadAllTimelines()
        let device = AppConfig.deviceName
        let modeName = mode.strategy.localizedName
        let spoken = Locale.kcPrefersChinese
            ? "已将\(device)切换为\(modeName)模式。"
            : "Switched \(device) to \(modeName) mode."
        return .result(dialog: IntentDialog(stringLiteral: spoken))
    }
}

struct TotalPowerIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Charger Power"
    static let description = IntentDescription("Returns how many watts your charger is delivering right now.")

    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let snapshot = try await ChargerSource.fetch()
        let watts = (snapshot.totalPower * 10).rounded() / 10
        return .result(value: watts, dialog: "\(KCFormat.watts(watts)) W across \(snapshot.chargingCount) ports")
    }
}
