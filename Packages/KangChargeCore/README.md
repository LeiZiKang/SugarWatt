# KangChargeCore

Shared local Swift Package powering **SugarWatt** ([macOS](../../Apps/macOS) and [iOS & watchOS](../../Apps/iOS)), part of the [SugarWatt monorepo](../../README.md).

## Modules

- **`KangChargeCore`**: HTTP+SSE MCP client for CANDYSIGN `ionbridge-mcp`, smart MCP URL/prompt extractor (`AppConfig.extractMCPInput`), typed models (including USB-PD battery fraction), Keychain & App Group storage, `EnergyEquivalentsCatalog`, and `EnergyLedger` (daily/port/hourly/weekday energy accumulator with optional iCloud KVS cross-device sync).
- **`KangChargeUI`**: Shared ceramic & graphite Apple-native SwiftUI design tokens (`KCStyle`), smart device SF Symbols (`KCDeviceSymbol`), reusable `CalendarHeatmapView` / `EnergyHeatmapView`, `PortEnergyDonutChart`, `EnergyTimePatternChart` (By Hour / By Weekday), `EnergyEquivalentsCard`, living 8-segment `PowerPressureMeter`, hardware UI atoms, and the cross-platform widget board (`KCWidgetRegistry`, `KCWidgetLayoutStore`, `KCBentoBoard`, `KCWidgetTileContent`, `KCDock`).
- **`KangChargeWidgetUI`**: WidgetKit views shared by the macOS and iOS widget extensions (`KCSmall/Medium/LargePowerWidget`, `KCEnergyHeatmapWidget`, `KCWidgetSurface`, `KCWidgetEntry`).

## Platforms

- macOS 14+
- iOS 17+
- watchOS 10+

## License

[MITNC-1.1](LICENSE)
