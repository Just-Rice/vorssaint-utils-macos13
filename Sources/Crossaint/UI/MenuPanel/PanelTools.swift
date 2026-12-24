// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// The tools that work inside the panel itself.
enum PanelHostedTool: String {
    case uninstaller, cleaner, urlCleaner, homebrew, media, clipboard, windowLayout, appUpdates, portManager

    var settingsPage: SettingsPage {
        switch self {
        case .uninstaller: return .uninstaller
        case .cleaner: return .cleaner
        case .urlCleaner: return .urlCleaner
        case .homebrew: return .homebrew
        case .media: return .media
        case .clipboard: return .clipboard
        case .windowLayout: return .windowLayout
        case .appUpdates: return .appUpdates
        case .portManager: return .portManager
        }
    }
}

/// One of those tools, filling the panel's page.
struct PanelHostedToolView: View {
    let tool: PanelHostedTool
    let close: () -> Void

    var body: some View {
        Group {
            switch tool {
            case .uninstaller: PanelUninstallerView(onClose: close)
            case .cleaner: PanelCleanerView(onClose: close)
            case .urlCleaner: PanelURLCleanerView(onClose: close)
            case .homebrew: PanelHomebrewView(onClose: close)
            case .media: PanelMediaView(onClose: close)
            case .clipboard: PanelClipboardView(onClose: close)
            case .windowLayout: PanelWindowLayoutView(onClose: close)
            case .appUpdates: PanelAppUpdatesView(onClose: close)
            case .portManager: PanelPortManagerView(onClose: close)
            }
        }
        .onAppear {
            // Homebrew browsing behaves like an ordinary popover. The others
            // are used together with apps outside the panel.
            PanelInteractionState.shared.viewKeepsPopoverOpen = tool != .homebrew
            PanelInteractionState.shared.hostedSettingsPage = tool.settingsPage
        }
        .onDisappear {
            PanelInteractionState.shared.viewKeepsPopoverOpen = false
            PanelInteractionState.shared.hostedSettingsPage = nil
        }
    }
}

/// Where opening a tool from the panel leads.
enum PanelToolRoute: Equatable {
    case section(PanelSectionID)
    case hosted(PanelHostedTool)
    /// Leaves the panel and starts right away.
    case run
    /// Works in the background, so opening it means its Settings page.
    case settings
}

extension AppFeature {
    /// Exhaustive by design, like `settingsDestination`: a new feature has to
    /// say where the panel takes the person.
    var panelRoute: PanelToolRoute {
        let route: PanelToolRoute
        switch self {
        case .keepAwake: route = .section(.keepAwake)
        case .brightness: route = .section(.brightness)
        case .mixer, .audioPriority: route = .section(.mixer)
        case .quickToggles, .micMute: route = .section(.toggles)
        case .wallpaper: route = .section(.wallpaper)
        case .monitorCPU, .monitorGPU, .monitorMemory, .connectedDevices: route = .section(.system)
        case .monitorNetwork: route = .section(.network)
        case .monitorDisk: route = .section(.disk)
        case .monitorPower: route = .section(.power)
        case .fanControl: route = .section(.fanControl)
        case .uninstaller: route = .hosted(.uninstaller)
        case .cleaner: route = .hosted(.cleaner)
        case .urlCleaner: route = .hosted(.urlCleaner)
        case .homebrew: route = .hosted(.homebrew)
        case .mediaTools: route = .hosted(.media)
        case .clipboardHistory: route = .hosted(.clipboard)
        case .windowLayout: route = .hosted(.windowLayout)
        case .appUpdates: route = .hosted(.appUpdates)
        case .portManager: route = .hosted(.portManager)
        case .screenshot, .screenOCR, .screenRecorder, .colorPicker, .cameraPreview, .scratchpad,
             .quickLauncher, .commandBar, .cleaningMode:
            route = .run
        case .switcher, .dockPreview, .dockClick, .windowMaximizer, .autoQuit, .spacesOrder,
             .scrollInverter, .scrollHorizontal, .focusFollowsMouse, .smoothScroll, .linearScroll,
             .mouseAcceleration, .mouseNavigation, .mouseButtonShortcuts, .middleClick, .mouseClickDebounce,
             .keyboardDebounce, .textSnippets, .superKey, .quitWindowProtection,
             .pastePlain, .finderCutPaste, .finderRename, .shelf, .diskImageInstaller,
             .soundOutputSwitcher, .musicBlock, .extraBrightness, .bluetoothSleep, .radialMenu, .killProcess,
             .notch, .notchCalendar, .notchNotifications, .notchGestures, .notchTimer, .notchAccessories,
             .notchLyrics, .notchQueue, .notchLiveEqualizer, .notchDownloads, .notchAgents, .notchWatch,
             .notchMascot:
            route = .settings
        }
        // A section hidden from the panel stays hidden; its tool is still
        // reachable through Settings.
        if case .section(let id) = route, !PanelLayout.isVisibleInPanel(id) { return .settings }
        return route
    }

    /// Installed, and with its own switch on where it has one.
    var isOnInPanel: Bool {
        guard isAvailable else { return false }
        let keys = enabledKeys
        return keys.isEmpty || keys.contains { UserDefaults.standard.bool(forKey: $0) }
    }

    /// The shortcut to show beside the tool, only while pressing it works.
    var panelShortcut: String? {
        let role: GlobalShortcutRole
        switch self {
        case .keepAwake: role = .keepAwake
        case .shelf: role = .shelf
        case .clipboardHistory: role = .clipboard
        case .soundOutputSwitcher: role = .soundOutputSwitcher
        case .pastePlain: role = .pastePlain
        case .finderRename: role = .finderRename
        case .colorPicker: role = .colorPicker
        case .screenOCR: role = .screenOCR
        case .micMute: role = .micMute
        case .quickLauncher: role = .quickLauncher
        case .screenshot: role = .screenshot
        case .cameraPreview: role = .cameraPreview
        case .radialMenu: role = .radialMenu
        case .scratchpad: role = .scratchpad
        case .commandBar: role = .commandBar
        case .screenRecorder: role = .screenRecorder
        default: return nil
        }
        guard role.isAvailable(using: { $0.isAvailable }),
              role.requiredEnableKeys.allSatisfy({ UserDefaults.standard.bool(forKey: $0) }) else { return nil }
        return role.savedShortcut.displayString
    }
}

/// Opening, switching and taking back, for every list of tools in the panel.
/// Main thread only.
final class PanelTools: ObservableObject {
    static let shared = PanelTools()

    struct Change {
        let message: String
        let undo: () -> Void
    }

    /// The last switch flipped from the panel, until the next one or until
    /// the panel opens again.
    @Published private(set) var change: Change?
    @Published private(set) var usage = PanelToolUsage.decode(
        UserDefaults.standard.string(forKey: DefaultsKey.panelToolUsage))

    private var searchKey: AppLanguage?
    private var searchEntries: [PanelToolSearch.Entry] = []

    private init() {}

    func clearChange() {
        if change != nil { change = nil }
    }

    func undoChange() {
        let undo = change?.undo
        change = nil
        undo?()
    }

    func recordOpening(_ feature: AppFeature) {
        usage = PanelToolUsage.recording(feature, in: usage)
        UserDefaults.standard.set(PanelToolUsage.encode(usage), forKey: DefaultsKey.panelToolUsage)
    }

    func results(for query: String) -> [AppFeature] {
        let language = L10n.shared.language
        if searchKey != language {
            searchEntries = Self.entries(language: language)
            searchKey = language
        }
        return PanelToolSearch.matches(query, in: searchEntries)
    }

    private static func entries(language: AppLanguage) -> [PanelToolSearch.Entry] {
        let strings = L10n.shared.s
        let hub = FeatureStrings.hub(language)
        // The option labels Settings search already files under each tool.
        var labels: [AppFeature: [String]] = [:]
        for item in SettingsDirectory.searchItems(strings, language: language) {
            for (keyword, owner) in zip(item.keywords, item.keywordFeatures) {
                if let owner { labels[owner, default: []].append(keyword) }
            }
        }
        return AppFeature.allCases.map { feature in
            PanelToolSearch.Entry(feature: feature,
                                  title: feature.hubTitle(strings, hub: hub),
                                  summary: feature.hubDescription(hub),
                                  keywords: labels[feature] ?? [])
        }
    }

    // MARK: - Switching

    /// Off is the hub's off: the tool leaves the app and costs nothing, its
    /// settings kept. On also turns on the tool's own switch, so it never
    /// comes back installed and idle.
    func set(_ feature: AppFeature, on: Bool) {
        guard feature.isOnInPanel != on else { return }
        let defaults = UserDefaults.standard
        let installed = Set(AppFeature.allCases.filter(\.isAvailable))
        // Only what was saved: a registered default read back as a value would
        // be written as a choice the person never made.
        let saved = Bundle.main.bundleIdentifier.flatMap { defaults.persistentDomain(forName: $0) } ?? [:]
        let switches = feature.enabledKeys.map { ($0, saved[$0]) }
        if on {
            var wanted = [feature]
            // An island extension does nothing without the island.
            if feature.group == .dynamicIsland, feature != .notch, !AppFeature.notch.isAvailable {
                wanted.insert(.notch, at: 0)
            }
            FeatureRuntime.shared.setAvailable(wanted, true)
            guard feature.isAvailable else { return }
            if let key = feature.enabledKeys.first, !feature.isOnInPanel {
                defaults.set(true, forKey: key)
                FeatureRuntime.shared.sync([feature])
            }
        } else {
            FeatureRuntime.shared.setAvailable([feature], false)
        }
        let strings = L10n.shared.s
        let name = feature.hubTitle(strings, hub: FeatureStrings.hub(L10n.shared.language))
        change = Change(message: FeatureStrings.lastBite(L10n.shared.language).turned(name, on: on)) {
            for (key, value) in switches { defaults.set(value, forKey: key) }
            let now = Set(AppFeature.allCases.filter(\.isAvailable))
            FeatureRuntime.shared.setAvailable(Array(now.subtracting(installed)), false)
            FeatureRuntime.shared.setAvailable(Array(installed.subtracting(now)), true, enablingFirstInstalls: false)
            FeatureRuntime.shared.sync([feature])
        }
    }

    // MARK: - Starting

    /// Closes the panel and starts the tool once it is off the screen, so a
    /// capture never has the panel in it.
    func run(_ feature: AppFeature) {
        appDelegate()?.closePopover()
        guard feature != .cleaningMode else {
            CleaningModeManager.shared.activate()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            switch feature {
            case .screenshot: ScreenshotService.shared.capture()
            case .screenOCR: ScreenTextService.shared.capture()
            case .screenRecorder: ScreenRecorderService.shared.toggle()
            case .colorPicker: ColorSamplerService.shared.pick()
            case .cameraPreview: CameraPreviewService.shared.show()
            case .scratchpad: ScratchpadService.shared.show()
            case .quickLauncher: QuickLauncherService.shared.show()
            case .commandBar: CommandBarService.shared.show()
            default: break
            }
        }
    }

    func openSettings(for feature: AppFeature) {
        let destination = feature.settingsDestination
        // Only the hub scrolls to a feature; anywhere else the target would
        // wait there for a visit that has nothing to do with it.
        SettingsRouter.shared.request(destination, targetFeature: destination.page == .features ? feature : nil,
                                      sidebarFeature: feature)
        appDelegate()?.openSettingsWindow()
    }
}
