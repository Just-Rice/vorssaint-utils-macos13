// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// Notices what the person changes in the Settings window and keeps the way
/// back open until the next change. Watches only while that window is key.
/// Main thread only.
final class SettingsUndo: ObservableObject {
    static let shared = SettingsUndo()

    enum Bar: Equatable {
        case changed(String)
        case undone(String)
    }

    @Published private(set) var bar: Bar?

    /// The name of the page on screen, for changes that belong to no single
    /// switch in the hub.
    var pageTitle: () -> String = { "" }

    private static let mergeWindow: TimeInterval = 1.5
    private var saved: [String: Any]?
    private var before: [String: Any?] = [:]
    private var lastChange = Date.distantPast
    private var clearWork: DispatchWorkItem?
    private var cancellables = Set<AnyCancellable>()

    private init() {}

    func start() {
        guard cancellables.isEmpty else { return }
        let center = NotificationCenter.default
        center.publisher(for: NSWindow.didBecomeKeyNotification)
            .filter { $0.object is SettingsWindow }
            .sink { [weak self] _ in self?.saved = Self.persisted() }
            .store(in: &cancellables)
        center.publisher(for: NSWindow.didResignKeyNotification)
            .filter { $0.object is SettingsWindow }
            .sink { [weak self] _ in self?.saved = nil }
            .store(in: &cancellables)
        center.publisher(for: NSWindow.willCloseNotification)
            .filter { $0.object is SettingsWindow }
            .sink { [weak self] _ in self?.clear() }
            .store(in: &cancellables)
        center.publisher(for: UserDefaults.didChangeNotification)
            .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.read() }
            .store(in: &cancellables)
        if NSApp.keyWindow is SettingsWindow { saved = Self.persisted() }
    }

    func undo() {
        guard case .changed(let title) = bar else { return }
        let defaults = UserDefaults.standard
        let runtime = FeatureRuntime.shared
        for (key, value) in before where Self.feature(owning: key) == nil {
            defaults.set(value, forKey: key)
        }
        for (key, value) in before {
            guard let feature = Self.feature(owning: key) else { continue }
            let wasAvailable = value as? Bool ?? (AppFeature.availabilityDefaults[key] as? Bool ?? true)
            runtime.setAvailable([feature], wasAvailable, enablingFirstInstalls: false)
        }
        // The page's own controls follow the saved value by themselves; the
        // services behind them read it again here.
        runtime.syncAtLaunch()
        before = [:]
        saved = Self.persisted()
        show(.undone(title), for: 4)
    }

    private func read() {
        guard let old = saved else { return }
        let new = Self.persisted()
        saved = new
        // A value a service saved on its own is not something the person did.
        guard Self.personJustActed else { return }
        let changes = SettingsChangeSupport.changes(from: old, to: new, keys: Self.trackedKeys)
        guard !changes.isEmpty else { return }
        let flipped = changes.keys.compactMap(Self.feature(owning:))
        let title = flipped.count == 1
            ? flipped[0].hubTitle(L10n.shared.s, hub: FeatureStrings.hub(L10n.shared.language))
            : pageTitle()
        guard !title.isEmpty else { return }
        let continues = bar == .changed(title) && Date().timeIntervalSince(lastChange) < Self.mergeWindow
            && !Set(before.keys).isDisjoint(with: changes.keys)
        before = continues ? SettingsChangeSupport.merging(before, with: changes) : changes
        lastChange = Date()
        show(.changed(title), for: nil)
    }

    private func show(_ next: Bar, for seconds: TimeInterval?) {
        clearWork?.cancel()
        clearWork = nil
        if bar != next { bar = next }
        guard let seconds else { return }
        let work = DispatchWorkItem { [weak self] in self?.clear() }
        clearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    private func clear() {
        clearWork?.cancel()
        clearWork = nil
        before = [:]
        if bar != nil { bar = nil }
    }

    private static let trackedKeys = SettingsChangeSupport.trackedKeys()
    private static let featuresByKey = Dictionary(uniqueKeysWithValues: AppFeature.allCases.map {
        ($0.availabilityKey, $0)
    })

    private static func feature(owning key: String) -> AppFeature? { featuresByKey[key] }

    /// Only what was saved, so a registered default never reads as a choice.
    private static func persisted() -> [String: Any] {
        Bundle.main.bundleIdentifier
            .flatMap { UserDefaults.standard.persistentDomain(forName: $0) } ?? [:]
    }

    private static var personJustActed: Bool {
        [CGEventType.leftMouseDown, .leftMouseUp, .leftMouseDragged, .keyDown].contains {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) < 2
        }
    }
}
