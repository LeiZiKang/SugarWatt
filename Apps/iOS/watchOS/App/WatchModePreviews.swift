import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - watchOS Digital Crown Charging Mode Switcher Prototypes (Options A / B / C)

enum WatchModeSheetStyle: String, Identifiable {
    case crownDial
    case crownWheelList
    case crownVerticalCards

    var id: String { rawValue }
}

/// Interactive Simulator & Canvas Lab allowing instant comparison of all 3 Digital Crown
/// mode-switching interactions (Option A Dial, Option B Wheel, Option C Vertical Cards).
struct WatchModeLabView: View {
    @State private var currentStrategy: ChargingStrategy = .fast
    @State private var presentedStyle: WatchModeSheetStyle?
    @State private var snapshot = KCDemo.snapshot()

    private var fraction: Double {
        snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    // Sculpted circular power ring + current mode readout
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.10), lineWidth: 7.5)
                        Circle()
                            .trim(from: 0, to: fraction)
                            .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: 7.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                Text(KCFormat.watts(snapshot.totalPower))
                                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                Text("W")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            HStack(spacing: 3) {
                                Image(systemName: currentStrategy.symbol)
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(KCStyle.accent)
                                Text(currentStrategy.localizedName)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(width: 92, height: 92)

                    Text("Tap a style, then spin Crown")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)

                    VStack(spacing: 6) {
                        labButton(
                            title: "Option A · Crown Dial",
                            symbol: "dial.medium.fill",
                            style: .crownDial
                        )
                        labButton(
                            title: "Option B · Crown Wheel",
                            symbol: "list.bullet.rectangle",
                            style: .crownWheelList
                        )
                        labButton(
                            title: "Option C · Vertical Cards",
                            symbol: "rectangle.stack.fill",
                            style: .crownVerticalCards
                        )
                    }
                }
                .padding(.horizontal, 4)
            }
            .navigationTitle("Crown Lab")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $presentedStyle) { style in
                switch style {
                case .crownDial:
                    CrownDialModeSheet(activeStrategy: $currentStrategy)
                case .crownWheelList:
                    CrownWheelListModeSheet(activeStrategy: $currentStrategy)
                case .crownVerticalCards:
                    CrownVerticalCardsSheet(activeStrategy: $currentStrategy)
                }
            }
        }
        .tint(KCStyle.accent)
    }

    private func labButton(title: String, symbol: String, style: WatchModeSheetStyle) -> some View {
        Button {
            presentedStyle = style
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KCStyle.accent)
                    .frame(width: 16)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.10))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Option A: Full-Screen Digital Crown Rotary Dial (Explicit @FocusState)

struct CrownDialModeSheet: View {
    @Binding var activeStrategy: ChargingStrategy
    @Environment(\.dismiss) private var dismiss

    private let strategies = ChargingStrategy.allCases
    @State private var crownValue: Double = 0
    @State private var confirmingReconnect = false
    @FocusState private var crownFocused: Bool

    private var selectedIndex: Int {
        min(max(Int(crownValue.rounded()), 0), strategies.count - 1)
    }

    private var selectedStrategy: ChargingStrategy {
        strategies[selectedIndex]
    }

    private var isAlreadyActive: Bool {
        selectedStrategy == activeStrategy
    }

    var body: some View {
        VStack(spacing: 7) {
            // Step indicator dots matching Digital Crown detents
            HStack(spacing: 5) {
                ForEach(strategies.indices, id: \.self) { idx in
                    let isSelected = idx == selectedIndex
                    let isActive = strategies[idx] == activeStrategy
                    Capsule()
                        .fill(isSelected ? KCStyle.accent : (isActive ? Color.white.opacity(0.6) : Color.white.opacity(0.2)))
                        .frame(width: isSelected ? 16 : 5, height: 5)
                }
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.8), value: selectedIndex)

            // Central tactile mode dial (explicitly focusable for Digital Crown)
            ZStack {
                Circle()
                    .fill(KCStyle.accent.opacity(isAlreadyActive ? 0.16 : 0.10))
                    .frame(width: 62, height: 62)
                Circle()
                    .strokeBorder(isAlreadyActive ? KCStyle.accent : Color.white.opacity(0.20), lineWidth: isAlreadyActive ? 2 : 1)
                    .frame(width: 62, height: 62)
                Image(systemName: selectedStrategy.symbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(isAlreadyActive ? KCStyle.accent : .primary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .focusable(true)
            .focused($crownFocused)
            .digitalCrownRotation(
                $crownValue,
                from: 0,
                through: Double(strategies.count - 1),
                by: 1,
                sensitivity: .low,
                isContinuous: false,
                isHapticFeedbackEnabled: true
            )
            .onTapGesture {
                crownFocused = true
                let next = (selectedIndex + 1) % strategies.count
                withAnimation(.snappy) { crownValue = Double(next) }
            }

            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Text(selectedStrategy.localizedName)
                        .font(.headline)
                        .lineLimit(1)
                    if isAlreadyActive {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(KCStyle.charging)
                    }
                }
                Text(selectedStrategy.needsConfirmation ? "Reconnects ports" : "Instant switch")
                    .font(.system(size: 10))
                    .foregroundStyle(selectedStrategy.needsConfirmation ? KCStyle.caution : .secondary)
            }

            // Bottom action button
            Button {
                if isAlreadyActive {
                    dismiss()
                } else if selectedStrategy.needsConfirmation {
                    confirmingReconnect = true
                } else {
                    activeStrategy = selectedStrategy
                    dismiss()
                }
            } label: {
                Text(isAlreadyActive ? "Current Mode" : "Apply")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(isAlreadyActive ? .secondary : KCStyle.accent)
            .controlSize(.small)
        }
        .padding(.horizontal, 8)
        .onAppear {
            if let idx = strategies.firstIndex(of: activeStrategy) {
                crownValue = Double(idx)
            }
        }
        .task {
            // Wait for sheet presentation transition to settle before claiming Crown focus
            try? await Task.sleep(for: .milliseconds(150))
            crownFocused = true
        }
        .confirmationDialog("Switch to \(selectedStrategy.localizedName)?", isPresented: $confirmingReconnect, titleVisibility: .visible) {
            Button("Switch Mode", role: .destructive) {
                activeStrategy = selectedStrategy
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(selectedStrategy.localizedSummary)
        }
    }
}

// MARK: - Option B: Native watchOS Crown Wheel Picker List (Auto-Focused)

struct CrownWheelListModeSheet: View {
    @Binding var activeStrategy: ChargingStrategy
    @Environment(\.dismiss) private var dismiss

    @State private var selection: ChargingStrategy = .fast
    @State private var confirmingReconnect = false
    @FocusState private var pickerFocused: Bool

    private var isAlreadyActive: Bool { selection == activeStrategy }

    var body: some View {
        VStack(spacing: 6) {
            Picker("Charging Mode", selection: $selection) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    HStack(spacing: 6) {
                        Image(systemName: strategy.symbol)
                            .font(.caption2)
                            .foregroundStyle(strategy == activeStrategy ? KCStyle.accent : .secondary)
                        Text(strategy.localizedName)
                            .font(.caption.weight(strategy == activeStrategy ? .semibold : .regular))
                            .lineLimit(1)
                    }
                    .tag(strategy)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .focused($pickerFocused)
            .frame(maxHeight: .infinity)

            Button {
                if isAlreadyActive {
                    dismiss()
                } else if selection.needsConfirmation {
                    confirmingReconnect = true
                } else {
                    activeStrategy = selection
                    dismiss()
                }
            } label: {
                Text(isAlreadyActive ? "Active" : "Apply \(selection.localizedName)")
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(isAlreadyActive ? .secondary : KCStyle.accent)
            .controlSize(.small)
        }
        .padding(.horizontal, 6)
        .onAppear { selection = activeStrategy }
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            pickerFocused = true
        }
        .confirmationDialog("Switch to \(selection.localizedName)?", isPresented: $confirmingReconnect, titleVisibility: .visible) {
            Button("Switch Mode", role: .destructive) {
                activeStrategy = selection
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(selection.localizedSummary)
        }
    }
}

// MARK: - Option C: Native watchOS 10+ Vertical Crown Paging Cards (Zero Focus Issues)

struct CrownVerticalCardsSheet: View {
    @Binding var activeStrategy: ChargingStrategy
    @Environment(\.dismiss) private var dismiss

    @State private var selection: ChargingStrategy = .fast
    @State private var confirmingStrategy: ChargingStrategy?

    var body: some View {
        TabView(selection: $selection) {
            ForEach(ChargingStrategy.allCases) { strategy in
                let isActive = strategy == activeStrategy
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(KCStyle.accent.opacity(isActive ? 0.22 : 0.10))
                            .frame(width: 52, height: 52)
                        Image(systemName: strategy.symbol)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(isActive ? KCStyle.accent : .primary)
                    }

                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Text(strategy.localizedName)
                                .font(.headline)
                                .lineLimit(1)
                            if isActive {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(KCStyle.charging)
                            }
                        }
                        Text(strategy.needsConfirmation ? "Reconnects ports" : "Instant switch")
                            .font(.system(size: 10))
                            .foregroundStyle(strategy.needsConfirmation ? KCStyle.caution : .secondary)
                    }

                    Button {
                        if isActive {
                            dismiss()
                        } else if strategy.needsConfirmation {
                            confirmingStrategy = strategy
                        } else {
                            activeStrategy = strategy
                            dismiss()
                        }
                    } label: {
                        Text(isActive ? "Current Mode" : "Apply")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(isActive ? .secondary : KCStyle.accent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 10)
                .tag(strategy)
            }
        }
        .tabViewStyle(.verticalPage)
        .onAppear { selection = activeStrategy }
        .confirmationDialog(
            "Switch to \(confirmingStrategy?.localizedName ?? "")?",
            isPresented: Binding(get: { confirmingStrategy != nil }, set: { if !$0 { confirmingStrategy = nil } }),
            titleVisibility: .visible
        ) {
            if let strategy = confirmingStrategy {
                Button("Switch Mode", role: .destructive) {
                    activeStrategy = strategy
                    confirmingStrategy = nil
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) { confirmingStrategy = nil }
        } message: {
            Text(confirmingStrategy?.localizedSummary ?? "")
        }
    }
}

// MARK: - Xcode Live Previews

#Preview("Crown Lab · A / B / C") {
    WatchModeLabView()
}

#Preview("Option A · Crown Dial") {
    CrownDialModeSheet(activeStrategy: .constant(.fast))
}

#Preview("Option B · Crown Wheel") {
    CrownWheelListModeSheet(activeStrategy: .constant(.fast))
}

#Preview("Option C · Vertical Crown Cards") {
    CrownVerticalCardsSheet(activeStrategy: .constant(.fast))
}
