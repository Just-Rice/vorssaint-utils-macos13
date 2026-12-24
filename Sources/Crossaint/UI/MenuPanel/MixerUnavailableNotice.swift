// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// What the mixer says on a macOS too old for per-app volume: why, which
/// sound tools do work here, and how to put the mixer away.
struct MixerUnavailableNotice: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var features = FeatureRuntime.shared

    private static let soundTools: [AppFeature] = [.soundOutputSwitcher, .audioPriority, .micMute]

    var body: some View {
        _ = features.revision
        let text = FeatureStrings.lastBite(l10n.language)
        let hub = FeatureStrings.hub(l10n.language)
        return LastBiteNotice(title: text.mixerTitle,
                              message: String(format: text.mixerBodyFormat, Self.systemName)) {
            VStack(spacing: 0) {
                ForEach(Self.soundTools, id: \.self) { tool in
                    LastBiteNoticeRow(title: tool.hubTitle(l10n.s, hub: hub)) {
                        Button(text.open) {
                            // Off is still an answer to "what works here", so
                            // opening one turns it on first.
                            if !tool.isAvailable { PanelTools.shared.set(tool, on: true) }
                            PanelTools.shared.openSettings(for: tool)
                        }
                        .buttonStyle(LastBiteButtonStyle(small: true))
                        .accessibilityLabel("\(text.open), \(tool.hubTitle(l10n.s, hub: hub))")
                    }
                }
            }
        } actions: {
            Button(text.hideMixer) { PanelTools.shared.set(.mixer, on: false) }
                .buttonStyle(LastBiteButtonStyle(primary: true))
        }
    }

    private static let systemName: String = {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(version.majorVersion).\(version.minorVersion)"
    }()
}
