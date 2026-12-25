# Changelog

All notable changes to **SugarWatt** are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [macOS 2.2.2] & [iOS / watchOS 1.3.2] - 2026-12-25

### Fixed
- **macOS Memory Growth**: Replaced rolling-timestamp Swift Charts views (`LiveLoadChart`, `EnergyTimePatternChart`, and dashboard sparklines) with pure SwiftUI `Canvas` rendering and fixed-slot axis labels, eliminated offscreen polling animations, and disabled `URLCache` on `MCPClient`.
- **Bidirectional iCloud Charging Mode Sync**: Fixed divergence between macOS, iOS, and watchOS by synchronizing `NSUbiquitousKeyValueStore`, reconciling newer local vs. remote timestamps on launch/wake/foreground, handling clock skew monotonically, and isolating Demo Mode so sample data never overwrites real synced state.
- **Website & Privacy Links**: Migrated all in-app website, privacy policy, terms of use, and static JSON fallback endpoints to the open-source GitHub Pages site (`https://leizikang.github.io/SugarWatt/`).

## [macOS 2.2.1] - 2026-12-17

### Added
- **This Mac Power**: View live Mac system draw and incoming adapter wattage on supported Macs in Overview or the menu bar capsule, even before connecting a desk charger.

## [iOS / watchOS 1.3.1] - 2026-12-01

### Added
- Optional charge-complete trickle notifications, live data-age badges on widgets and Live Activities, Siri port-off confirmation, and Settings links to Privacy Policy and Terms of Use.

### Fixed
- Preserved active tab, sheets, and edit state across iPhone orientation changes; added VoiceOver support for gauges, charts, and brightness sliders.

## [macOS 2.2.0] & [iOS / watchOS 1.3.0] - 2026-11-29

### Added
- Unified `SugarWatt.xcodeproj` monorepo with shared `KangChargeCore`, `KangChargeUI`, and `KangChargeWidgetUI` packages in Swift 6 strict concurrency mode.
- Adaptive Bento Overview & Widget Store (`1×1` / `2×1` drag-and-drop cards), car-style power gauges (Speedometer / Tachometer), macOS floating power pill, iOS Liquid Glass tabs, Lock Screen Live Activity & Dynamic Island, and iCloud KVS charging mode sync.

## [macOS 2.1.0] & [iOS / watchOS 1.2.0] - 2026-11-29

### Added
- Siri voice shortcuts for switching charging modes, Apple Watch Digital Crown vertical mode cards, tactile Controls deck, and GitHub-hosted Energy Equivalents catalog.

## [macOS 2.0.0] & [iOS / watchOS 1.1.0] - 2026-11-27

### Added
- Initial public App Store and open-source releases for macOS, iOS, watchOS, and WidgetKit.
