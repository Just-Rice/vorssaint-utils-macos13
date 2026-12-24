// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// Where the menu panel is: its first screen, the whole list of tools, or one
/// tool with a way back.
enum PanelPage: Equatable {
    case home, allTools
    case section(PanelSectionID)
    case hosted(PanelHostedTool)
}

/// What the panel opens on: Keep awake, then the few tools this person uses.
struct PanelHomeView: View {
    let open: (AppFeature) -> Void
    let openKeepAwake: () -> Void
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var features = FeatureRuntime.shared
    @ObservedObject private var tools = PanelTools.shared
    @ObservedObject private var permissionWatch = PermissionWatch.shared
    @ObservedObject private var permissions = Permissions.shared
    @AppStorage(DefaultsKey.panelShowKeepAwake) private var showKeepAwake = true

    private var strings: LastBiteStrings { FeatureStrings.lastBite(l10n.language) }

    var body: some View {
        _ = (features.revision, showKeepAwake)
        let missing = PanelToolRow.missingPermissions(permissions)
        let list = PanelToolUsage.shortList(usage: tools.usage) {
            // Keep awake already has the top of the screen.
            $0 != .keepAwake && $0.isOnInPanel
        }
        return VStack(alignment: .leading, spacing: 14) {
            if permissionWatch.notice != nil {
                PermissionLossNotice()
                Divider()
            }
            if PanelLayout.isVisibleInPanel(.keepAwake) {
                KeepAwakeHero(openOptions: openKeepAwake)
                Divider()
            }
            if !list.tools.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    PanelListHeading(list.isHabit ? strings.mostUsed : strings.goodToStart)
                    ForEach(list.tools, id: \.self) { feature in
                        PanelToolRow(feature: feature, missingPermission: missing[feature], detailed: false,
                                     open: { open(feature) })
                    }
                }
            }
        }
    }
}

/// Every tool there is, or the ones that match what was typed.
struct PanelToolList: View {
    /// Nil lists everything, by group.
    let query: String?
    /// The panel's own screens, offered above the full list.
    let sections: [PanelSectionID]
    let open: (AppFeature) -> Void
    let openSection: (PanelSectionID) -> Void
    let browseAll: () -> Void
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var features = FeatureRuntime.shared
    @ObservedObject private var tools = PanelTools.shared
    @ObservedObject private var permissions = Permissions.shared

    private var strings: LastBiteStrings { FeatureStrings.lastBite(l10n.language) }

    var body: some View {
        _ = features.revision
        let missing = PanelToolRow.missingPermissions(permissions)
        return VStack(alignment: .leading, spacing: 14) {
            if let query {
                let results = tools.results(for: query)
                if results.isEmpty {
                    LastBiteNotice(title: strings.noneTitle, message: strings.noneBody) {
                        EmptyView()
                    } actions: {
                        Button(strings.browseAll(features.installableCount), action: browseAll)
                            .buttonStyle(LastBiteButtonStyle())
                    }
                    .padding(.vertical, 8)
                } else {
                    rows(results, missing: missing)
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(sections) { section in
                        PanelSectionRow(section: section) { openSection(section) }
                    }
                }
                let hub = FeatureStrings.hub(l10n.language)
                ForEach(FeatureGroup.allCases, id: \.self) { group in
                    VStack(alignment: .leading, spacing: 2) {
                        PanelListHeading(CommandBarCatalog.groupTitle(group, hub: hub))
                        rows(AppFeature.features(in: group), missing: missing)
                    }
                }
            }
        }
    }

    private func rows(_ list: [AppFeature], missing: [AppFeature: PermissionKind]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(list, id: \.self) { feature in
                PanelToolRow(feature: feature, missingPermission: missing[feature], detailed: true,
                             open: { open(feature) })
            }
        }
    }
}

struct PanelListHeading: View {
    private let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct PanelSectionRow: View {
    let section: PanelSectionID
    let open: () -> Void
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        Button(action: open) {
            HStack(spacing: 10) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 20)
                Text(section.title(l10n.s))
                    .font(.system(size: 13, weight: .medium))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .panelToolRowLayout(minHeight: 34)
        }
        .buttonStyle(PanelToolRowStyle())
    }
}

/// One tool: a single line with its shortcut, or its name, what it does and a
/// switch.
struct PanelToolRow: View {
    let feature: AppFeature
    var missingPermission: PermissionKind?
    let detailed: Bool
    let open: () -> Void
    @ObservedObject private var l10n = L10n.shared

    /// Tools that are on and cannot work yet, with what each one waits for.
    static func missingPermissions(_ permissions: Permissions) -> [AppFeature: PermissionKind] {
        var missing: [AppFeature: PermissionKind] = [:]
        if !permissions.screenRecording {
            for feature in AppFeature.activeFeatures(using: .screenRecording) { missing[feature] = .screenRecording }
        }
        if !permissions.accessibility {
            for feature in AppFeature.activeFeatures(using: .accessibility) { missing[feature] = .accessibility }
        }
        return missing
    }

    private var strings: LastBiteStrings { FeatureStrings.lastBite(l10n.language) }
    private var hub: FeatureHubStrings { FeatureStrings.hub(l10n.language) }

    private var title: String {
        if feature == .screenRecorder, feature.isAvailable, ScreenRecorderService.shared.isRecording {
            return FeatureStrings.recorder(l10n.language).stopButton
        }
        return feature.hubTitle(l10n.s, hub: hub)
    }

    private var caption: String {
        if let reason = feature.installBlockedReason { return reason }
        if let missingPermission { return missingPermission.panelCaption(l10n.s) }
        return feature.hubDescription(hub)
    }

    var body: some View {
        let isOn = feature.isOnInPanel
        let blocked = feature.installBlockedReason != nil
        HStack(spacing: 8) {
            Button {
                if let missingPermission, isOn {
                    missingPermission.request()
                } else if isOn {
                    open()
                } else {
                    PanelTools.shared.set(feature, on: true)
                }
            } label: {
                label
            }
            .buttonStyle(PanelToolRowStyle())
            .disabled(blocked)
            if detailed, !blocked {
                switchButton(isOn: isOn)
            }
        }
        .opacity(blocked ? 0.55 : 1)
    }

    private var label: some View {
        HStack(spacing: 10) {
            if !detailed {
                Image(systemName: feature.symbolName)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 20)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                if detailed || missingPermission != nil {
                    Text(caption)
                        .font(.system(size: 11))
                        .foregroundStyle(missingPermission == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            if !detailed, let shortcut = feature.panelShortcut {
                Text(shortcut)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .panelToolRowLayout(minHeight: detailed ? 44 : 36)
    }

    private func switchButton(isOn: Bool) -> some View {
        Button(isOn ? strings.on : strings.off) {
            PanelTools.shared.set(feature, on: !isOn)
        }
        .buttonStyle(PanelSwitchChipStyle(isOn: isOn))
        .fixedSize()
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? strings.on : strings.off)
    }
}

extension PermissionKind {
    func panelCaption(_ s: Strings) -> String {
        "\(s.permissionRequired): \(self == .screenRecording ? s.permissionScreenRecording : s.permissionAccessibility)"
    }

    func request() {
        if self == .screenRecording {
            Permissions.shared.requestScreenRecording()
        } else {
            Permissions.shared.requestAccessibility()
        }
    }
}

private struct PanelSwitchChipStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11.5, weight: .semibold))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(minWidth: 38, minHeight: 24)
            .foregroundStyle(isOn ? LastBite.inkOnButter : Color.primary)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isOn ? LastBite.butter : Color.primary.opacity(0.08)))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Rectangle())
    }
}

/// A row that lights up under the pointer, edge to edge with its neighbors.
struct PanelToolRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Row(configuration: configuration)
    }

    private struct Row: View {
        let configuration: Configuration
        @State private var hovering = false
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .background(RoundedRectangle(cornerRadius: LastBite.corner, style: .continuous)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.10 : hovering && isEnabled ? 0.055 : 0)))
                .onHover { hovering = $0 }
        }
    }
}

private extension View {
    func panelToolRowLayout(minHeight: CGFloat) -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .contentShape(Rectangle())
    }
}

// MARK: - Search

struct PanelSearchField: View {
    @Binding var query: String
    var isFocused: FocusState<Bool>.Binding
    /// Nil on the first screen, where there is nowhere to go back to.
    let back: (() -> Void)?
    let submit: () -> Void
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        let strings = FeatureStrings.lastBite(l10n.language)
        HStack(spacing: 8) {
            if let back {
                PanelBackButton(action: back)
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 24)
                    .accessibilityHidden(true)
            }
            TextField(strings.searchPlaceholder, text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 15, weight: .medium))
                .focused(isFocused)
                .onSubmit(submit)
                .accessibilityLabel(strings.searchPlaceholder)
            if !query.isEmpty {
                Button(strings.clear) {
                    query = ""
                    isFocused.wrappedValue = true
                }
                .buttonStyle(LastBiteButtonStyle(small: true))
                .fixedSize()
            } else if AppInfo.isBeta {
                Button {
                    appDelegate()?.openFeedbackWindow()
                } label: {
                    Text(l10n.s.betaBadgeLabel)
                }
                .buttonStyle(LastBiteButtonStyle(small: true))
                .fixedSize()
                .help(FeatureStrings.feedback(l10n.language).openButton)
            }
        }
    }
}

struct PanelBackButton: View {
    let action: () -> Void
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 24, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(SettingsNavigationStrings.localized(l10n.language).back)
        .accessibilityLabel(SettingsNavigationStrings.localized(l10n.language).back)
    }
}

// MARK: - Keep awake

/// The panel's one big number, and the croissant that goes with it.
struct KeepAwakeHero: View {
    let openOptions: () -> Void
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var awake = KeepAwakeManager.shared
    @ObservedObject private var trail = KeepAwakeTrail.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var strings: LastBiteStrings { FeatureStrings.lastBite(l10n.language) }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { context in
            VStack(alignment: .leading, spacing: 12) {
                Button(action: openOptions) {
                    summary(now: context.date)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(l10n.s.keepAwakeOptions)
                actions(now: context.date)
            }
            .animation(LastBite.settle(reduceMotion: reduceMotion), value: awake.isActive)
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    @ViewBuilder
    private func summary(now: Date) -> some View {
        if awake.isActive {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .bottom, spacing: 8) {
                    bigNumber(now: now)
                    Spacer(minLength: 0)
                    CroissantView(piecesLeft: trail.piecesLeft, width: 104)
                        .padding(.bottom, 4)
                }
                sentence(activeSentence)
            }
        } else {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(trail.canUndoStop(now: now) ? strings.stoppedTitle : strings.idleTitle)
                        .font(.system(size: 17, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    sentence(idleSentence(now: now))
                }
                Spacer(minLength: 0)
                CroissantView(piecesLeft: KeepAwakeBites.pieceCount, width: 56)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func bigNumber(now: Date) -> some View {
        if let end = awake.endDate {
            let minutes = KeepAwakeBites.minutesLeft(until: end, now: now)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(minutes > 60 ? String(format: "%d:%02d", minutes / 60, minutes % 60) : "\(minutes)")
                    .font(.system(size: 52, weight: .semibold))
                    .monospacedDigit()
                    .tracking(-2)
                    .contentTransition(.numericText())
                Text(minutes > 60 ? strings.hoursUnit : strings.minutesUnit)
                    .font(.system(size: 17, weight: .semibold))
            }
            .lineLimit(1)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LastBiteText.duration(TimeInterval(minutes * 60), language: l10n.language))
        } else {
            Text("∞")
                .font(.system(size: 52, weight: .semibold))
                .accessibilityHidden(true)
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var activeSentence: String {
        if awake.sessionTrigger == .automation {
            return FeatureStrings.keepAwakeAutomation(l10n.language).activeStatus(for: awake.activeAutomationConditions)
        }
        guard let end = awake.endDate else { return strings.awakeNoEnd }
        return strings.awakeUntil(LastBiteText.clock(end, language: l10n.language))
    }

    private func idleSentence(now: Date) -> String {
        if trail.canUndoStop(now: now), let stopped = trail.stopped {
            guard let end = stopped.end else { return strings.stoppedNoEnd }
            return strings.stoppedLeft(LastBiteText.duration(end.timeIntervalSince(stopped.stoppedAt),
                                                             language: l10n.language))
        }
        // Battery protection ends a session the moment it starts, so say why
        // the button would seem to do nothing.
        if let percent = awake.batteryProtectionPercent() {
            return KeepAwakeCard.batteryNote(percent, language: l10n.language)
        }
        return strings.idleBody
    }

    @ViewBuilder
    private func actions(now: Date) -> some View {
        HStack(spacing: 8) {
            if awake.isActive {
                if awake.endDate != nil {
                    Button(strings.addTime) { awake.extend(minutes: 15) }
                        .buttonStyle(LastBiteButtonStyle(primary: true))
                }
                Button(strings.letItSleep) { awake.toggle() }
                    .buttonStyle(LastBiteButtonStyle(primary: awake.endDate == nil))
            } else {
                if trail.canUndoStop(now: now) {
                    Button(strings.undo) { trail.undoStop() }
                        .buttonStyle(LastBiteButtonStyle(primary: true))
                    Button(strings.startHour) { awake.activate(minutes: 60) }
                        .buttonStyle(LastBiteButtonStyle())
                } else {
                    Button(strings.startHour) { awake.activate(minutes: 60) }
                        .buttonStyle(LastBiteButtonStyle(primary: true))
                    Button(l10n.s.indefinite) { awake.activate(minutes: 0) }
                        .buttonStyle(LastBiteButtonStyle())
                }
            }
        }
    }
}
