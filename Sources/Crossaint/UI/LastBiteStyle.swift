// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The app's design language in code; docs/DESIGN.md says why. Neutral
/// surfaces, one accent (butter), one type family, one spacing step of 4 pt.
enum LastBite {
    /// Fills only, always under `inkOnButter`: butter is too light to read as
    /// text or as a thin line on a light surface.
    static let butter = Color(red: 0.957, green: 0.725, blue: 0.259)
    static let inkOnButter = Color(red: 0.110, green: 0.106, blue: 0.098)

    /// Butter dark enough to carry white text and to be read on its own, for
    /// the controls the system draws: switches, selected chips, links.
    static func control(for scheme: ColorScheme) -> Color {
        scheme == .light ? Color(red: 0.635, green: 0.408, blue: 0.0) : Color(red: 0.788, green: 0.541, blue: 0.110)
    }

    /// The same color where AppKit has to resolve it, for controls that are
    /// redrawn by hand when the appearance changes.
    static let controlColor = NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return NSColor(control(for: isDark ? .dark : .light))
    }

    /// The pieces already eaten.
    static func eaten(for scheme: ColorScheme) -> Color {
        scheme == .light ? Color(red: 0.890, green: 0.878, blue: 0.851) : Color.white.opacity(0.16)
    }

    static let corner: CGFloat = 9

    /// Settles like something with weight, and stands still for anyone who
    /// asked the system for less motion.
    static func settle(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82)
    }
}

private struct LastBiteTint: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .tint(LastBite.control(for: colorScheme))
            // What `Color.accentColor` resolves to in the views below.
            .accentColor(LastBite.control(for: colorScheme))
    }
}

extension View {
    /// One accent for a whole surface, whatever accent the system is set to.
    func lastBiteTint() -> some View { modifier(LastBiteTint()) }
}

/// The one button shape of the panel: butter for the step the screen is
/// about, outlined for the other one.
struct LastBiteButtonStyle: ButtonStyle {
    var primary = false
    var small = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: small ? 7 : LastBite.corner, style: .continuous)
        return configuration.label
            .font(.system(size: small ? 11 : 12, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, small ? 9 : 12)
            .frame(minHeight: small ? 24 : 32)
            .foregroundStyle(primary ? LastBite.inkOnButter : Color.primary)
            .background(shape.fill(primary ? LastBite.butter : PanelSurface.raisedFill(for: colorScheme)))
            .overlay(shape.strokeBorder(primary ? Color.clear : PanelSurface.border(for: colorScheme), lineWidth: 1))
            .overlay(shape.fill(Color.black.opacity(configuration.isPressed ? 0.10 : 0)))
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(shape)
    }
}

/// One piece of the mark, placed among its six neighbors.
private struct CroissantPiece: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        Path(CroissantGeometry.pieces[index]).applying(CroissantGeometry.transform(fitting: rect))
    }
}

/// The croissant with its right-hand pieces eaten.
struct CroissantView: View {
    let piecesLeft: Int
    var width: CGFloat
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<KeepAwakeBites.pieceCount, id: \.self) { index in
                CroissantPiece(index: index)
                    .fill(index < piecesLeft ? Color.primary : LastBite.eaten(for: colorScheme))
            }
        }
        .frame(width: width, height: width * CroissantGeometry.bounds.height / CroissantGeometry.bounds.width)
        .animation(LastBite.settle(reduceMotion: reduceMotion), value: piecesLeft)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FeatureStrings.lastBite(l10n.language).pieces(piecesLeft))
    }
}

/// The one layout for a moment that needs the person: what happened, why, the
/// details, then a single main action. Every failure and every result that can
/// be taken back uses it, so they all read the same way.
struct LastBiteNotice<Details: View, Actions: View>: View {
    let title: String
    var message: String?
    @ViewBuilder var details: () -> Details
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let message {
                Text(message)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 5)
            }
            details()
                .padding(.top, 8)
            HStack(spacing: 8) {
                actions()
                Spacer(minLength: 0)
            }
            .padding(.top, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A detail inside a notice: a name, and what is true of it or can be done.
struct LastBiteNoticeRow<Trailing: View>: View {
    let title: String
    var caption: String?
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                    if let caption {
                        Text(caption)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
                trailing()
            }
            .frame(minHeight: 34)
            .padding(.vertical, 2)
        }
    }
}

extension LastBiteNoticeRow where Trailing == Text {
    init(title: String, caption: String? = nil, value: String) {
        self.title = title
        self.caption = caption
        trailing = {
            Text(value)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
    }
}

/// What just changed, with the way back beside it.
struct LastBiteChangeBar: View {
    let message: String
    var undoTitle: String?
    var undo: () -> Void = {}

    var body: some View {
        HStack(spacing: 10) {
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let undoTitle {
                Button(undoTitle, action: undo)
                    .buttonStyle(LastBiteButtonStyle(small: true))
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .contain)
    }
}
