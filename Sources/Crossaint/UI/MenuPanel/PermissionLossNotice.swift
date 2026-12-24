// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The first thing in the panel after an update that cost it a permission.
struct PermissionLossNotice: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var watch = PermissionWatch.shared

    /// Tools named one by one before the rest is only counted.
    private static let namedTools = 4

    private var strings: LastBiteStrings { FeatureStrings.lastBite(l10n.language) }

    var body: some View {
        Group {
            switch watch.notice {
            case .lost(let tools):
                LastBiteNotice(title: strings.lost(tools.count), message: strings.lostBody) {
                    rows(tools)
                } actions: {
                    Button(strings.turnBackOn) { watch.turnBackOn() }
                        .buttonStyle(LastBiteButtonStyle(primary: true))
                    Button(strings.notNow) { watch.dismiss() }
                        .buttonStyle(LastBiteButtonStyle())
                }
            case .asked(let tools):
                LastBiteNotice(title: strings.lost(tools.count), message: strings.lostAsked) {
                    rows(tools)
                } actions: {
                    Button(strings.notNow) { watch.dismiss() }
                        .buttonStyle(LastBiteButtonStyle())
                }
            case .restored(let tools):
                LastBiteNotice(title: String(format: strings.lostDoneFormat, strings.tools(tools.count))) {
                    EmptyView()
                } actions: {
                    Button(strings.done) { watch.dismiss() }
                        .buttonStyle(LastBiteButtonStyle(primary: true))
                }
            case nil:
                EmptyView()
            }
        }
        .padding(.horizontal, 8)
    }

    private func rows(_ tools: [AppFeature]) -> some View {
        let hub = FeatureStrings.hub(l10n.language)
        let named = tools.count > Self.namedTools ? Array(tools.prefix(Self.namedTools - 1)) : tools
        return VStack(spacing: 0) {
            ForEach(named, id: \.self) { tool in
                LastBiteNoticeRow(title: tool.hubTitle(l10n.s, hub: hub), value: strings.waiting)
            }
            if tools.count > named.count {
                LastBiteNoticeRow(title: "+ " + strings.tools(tools.count - named.count), value: strings.waiting)
            }
        }
    }
}
