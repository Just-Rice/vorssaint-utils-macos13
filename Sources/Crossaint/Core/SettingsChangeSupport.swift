// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Which saved values count as a setting the person just changed, and what
/// they were before. Pure, so what can and cannot be undone is pinned by tests.
enum SettingsChangeSupport {
    /// Portable preferences that are bookkeeping rather than a choice, or that
    /// a plain write cannot put back.
    static let ignoredKeys: Set<String> = [
        DefaultsKey.language,
        DefaultsKey.hasOnboarded,
        DefaultsKey.onboardingStep,
        DefaultsKey.featuresOnboardingVersion,
        DefaultsKey.lastUpdateIntroVersion,
        DefaultsKey.supportUpdateIntroVersion,
        DefaultsKey.updateHighlightsSeenVersion,
        DefaultsKey.featureHubKeptFeatures,
        DefaultsKey.brightnessUpdatePromptState,
        DefaultsKey.panelCollapsedResetVersion,
        DefaultsKey.panelCollapsedSections,
        DefaultsKey.notchInitialExtensionsInstalled,
    ]

    static func trackedKeys() -> Set<String> {
        SettingsBackupSupport.exportKeys().subtracting(ignoredKeys)
    }

    /// Switches, numbers and named choices. Lists and encoded models are kept
    /// in memory by the tool that owns them, which would not notice the old
    /// value coming back and would write its own over it.
    static func canRestore(_ value: Any?) -> Bool {
        guard let value else { return true }
        if value is NSNumber { return true }
        guard let text = value as? String else { return false }
        return text.count <= 40 && !text.contains { ",{}[]\n".contains($0) }
    }

    /// The old value of every key that differs, nil where nothing was saved.
    static func changes(from old: [String: Any], to new: [String: Any],
                        keys: Set<String>) -> [String: Any?] {
        var changes: [String: Any?] = [:]
        for key in keys {
            let before = old[key], after = new[key]
            guard !isEqual(before, after), canRestore(before), canRestore(after) else { continue }
            changes.updateValue(before, forKey: key)
        }
        return changes
    }

    /// A slider dragged for a second is one change, and its way back leads to
    /// where the drag began.
    static func merging(_ earlier: [String: Any?], with later: [String: Any?]) -> [String: Any?] {
        earlier.merging(later) { first, _ in first }
    }

    private static func isEqual(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): return true
        case let (left as NSObject, right as NSObject): return left.isEqual(right)
        default: return false
        }
    }
}
