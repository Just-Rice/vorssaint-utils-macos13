// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// The croissant as a timer: seven pieces, eaten from the right as a Keep
/// awake session runs down. Pure rules and geometry, so the menu bar glyph and
/// the panel can never disagree about how much is left.
enum KeepAwakeBites {
    static let pieceCount = 7

    /// How long a whole croissant lasts for the session ending at `newEnd`.
    /// Adding time keeps the length it had, or grows it when the session now
    /// outlasts it. An earlier end is a different, shorter session, which
    /// starts whole again.
    static func fullLength(previous: TimeInterval?, previousEnd: Date?, newEnd: Date, now: Date) -> TimeInterval {
        let remaining = max(0, newEnd.timeIntervalSince(now))
        guard let previous, let previousEnd, newEnd >= previousEnd else { return remaining }
        return max(previous, remaining)
    }

    /// A session with no end never loses a piece, and a running one never
    /// shows an empty plate: the last piece stays until the session is over.
    static func piecesLeft(remaining: TimeInterval?, fullLength: TimeInterval?) -> Int {
        guard let remaining, let fullLength, fullLength > 0 else { return pieceCount }
        let share = max(0, remaining) / fullLength * Double(pieceCount)
        return min(pieceCount, max(1, Int(share.rounded(.up))))
    }

    /// How long before the end the last-bite notice goes out: five minutes,
    /// or the last piece of a shorter session. Nothing for a session too short
    /// for a warning to be of use.
    static func noticeLead(fullLength: TimeInterval) -> TimeInterval? {
        let lead = min(5 * 60, fullLength / Double(pieceCount))
        return lead >= 60 ? lead : nil
    }

    /// Minutes as the panel's big number shows them: rounded up, so a session
    /// just started reads as the length that was picked.
    static func minutesLeft(until end: Date, now: Date) -> Int {
        max(1, Int((end.timeIntervalSince(now) / 60).rounded(.up)))
    }
}

/// The seven pieces of the brand mark, left to right, traced from
/// Resources/Brand/logo.png in its own 1024-point space with y growing down.
enum CroissantGeometry {
    static let bounds = CGRect(x: 19, y: 228, width: 985, height: 577)

    static let pieces: [CGPath] = outlines.map(path(from:))

    /// Every piece's path scaled to fit `rect`, centered, y growing down.
    static func transform(fitting rect: CGRect) -> CGAffineTransform {
        let scale = min(rect.width / bounds.width, rect.height / bounds.height)
        return CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -bounds.midX, y: -bounds.midY)
    }

    /// Reads the absolute M, L, C and Z commands the tracing uses.
    static func path(from outline: String) -> CGPath {
        let path = CGMutablePath()
        var command: Character = "M"
        var numbers: [CGFloat] = []
        var number = ""

        func finishNumber() {
            guard !number.isEmpty else { return }
            if let value = Double(number) { numbers.append(CGFloat(value)) }
            number = ""
            switch command {
            case "M" where numbers.count == 2:
                path.move(to: CGPoint(x: numbers[0], y: numbers[1]))
                numbers.removeAll()
            case "L" where numbers.count == 2:
                path.addLine(to: CGPoint(x: numbers[0], y: numbers[1]))
                numbers.removeAll()
            case "C" where numbers.count == 6:
                path.addCurve(to: CGPoint(x: numbers[4], y: numbers[5]),
                              control1: CGPoint(x: numbers[0], y: numbers[1]),
                              control2: CGPoint(x: numbers[2], y: numbers[3]))
                numbers.removeAll()
            default:
                break
            }
        }

        for character in outline {
            switch character {
            case "M", "L", "C":
                finishNumber()
                command = character
                numbers.removeAll()
            case "Z":
                finishNumber()
                path.closeSubpath()
            case " ", ",":
                finishNumber()
            default:
                number.append(character)
            }
        }
        finishNumber()
        return path
    }

    private static let outlines = [
        "M124 791C145 780 164 747 164 720C164 717 164 717 159 718C134 726 95 722 71 710C63 706 48 696 47 694C40 684 43 722 50 742C65 784 96 805 124 791Z",
        "M146 699C177 693 206 676 226 652C232 644 232 645 223 642C154 616 108 552 105 479C104 469 104 469 100 472C99 473 97 474 96 474C94 474 72 493 65 501C34 537 19 591 30 626C30 627 32 631 33 634C46 681 96 709 146 699Z",
        "M314 630C337 627 350 623 369 614C377 610 379 608 376 607C372 605 352 589 342 579C284 522 264 444 286 368C287 364 289 360 289 358C296 342 304 326 311 314L317 305L312 304C306 303 283 305 272 306C181 321 117 404 127 492C130 515 140 543 154 562C168 583 185 598 208 611C213 614 223 619 232 622C233 622 236 624 239 624C242 625 246 626 248 627C253 629 270 631 282 632C289 633 304 632 314 630Z",
        "M539 625C545 624 552 623 553 623C581 616 594 612 613 602C709 553 750 443 708 351C706 348 705 345 705 344C705 344 702 340 699 334C679 299 649 271 611 253C602 248 597 246 580 240C576 238 560 234 548 232C529 228 494 228 475 232C463 234 447 238 442 240C426 246 421 248 412 253C374 271 344 299 324 334C321 340 318 344 318 344C318 345 317 348 315 351C310 363 304 381 301 398C299 407 299 449 301 458C322 567 425 639 539 625Z",
        "M757 630C763 630 768 629 770 628C777 627 789 623 792 622C800 619 810 614 816 611C827 605 831 601 841 593C870 569 891 530 896 492C906 404 842 321 751 306C740 305 717 303 711 304L706 305L712 314C719 326 727 342 734 358C759 421 744 505 698 561C686 575 655 604 647 607C644 608 646 610 654 614C677 625 693 629 725 632C730 633 745 632 757 630Z",
        "M916 700C952 693 981 667 990 634C991 631 993 627 993 626C1004 591 989 537 958 501C951 493 929 474 927 474C926 474 924 473 923 472C919 469 919 469 918 479C915 552 869 616 800 642C791 645 791 644 797 652C827 687 877 707 916 700Z",
        "M927 794C947 787 963 770 973 742C980 722 983 684 976 694C975 696 960 706 952 710C928 722 889 726 864 718C859 717 859 717 859 720C859 728 864 748 870 759C882 786 906 800 927 794Z",
    ]
}
