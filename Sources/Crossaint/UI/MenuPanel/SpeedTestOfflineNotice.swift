// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// Stands in for the speed test while there is no connection to measure.
struct SpeedTestOfflineNotice: View {
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        let text = FeatureStrings.lastBite(l10n.language)
        LastBiteNotice(title: text.offlineTitle, message: text.offlineBody) {
            EmptyView()
        } actions: {
            Button(text.openWiFi) { SpeedTestWaiter.shared.openWiFiSettings() }
                .buttonStyle(LastBiteButtonStyle(primary: true))
            Button(text.dontWait) { SpeedTestWaiter.shared.stopWaiting() }
                .buttonStyle(LastBiteButtonStyle())
        }
    }
}
