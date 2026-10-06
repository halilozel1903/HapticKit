import Foundation
#if os(watchOS)
import WatchKit
#endif

/// The system feedback styles shared by SwiftUI's `sensoryFeedback` on iPhone and Apple Watch.
///
/// Built-in patterns name their closest one, so `.haptic(_:trigger:playback:)` can fall back
/// to `sensoryFeedback` and Apple Watch can play the matching system haptic.
public enum HapticSystemFeedback: String, CaseIterable, Hashable, Sendable {
    case success
    case warning
    case error
    case selection
    case increase
    case decrease
    case start
    case stop
    case lightImpact
    case mediumImpact
    case heavyImpact

    /// The Apple Watch haptic that feels closest.
    public var watchHaptic: WatchHaptic {
        switch self {
        case .success: .success
        case .warning: .retry
        case .error: .failure
        case .selection, .lightImpact, .mediumImpact: .click
        case .increase: .directionUp
        case .decrease: .directionDown
        case .start, .heavyImpact: .start
        case .stop: .stop
        }
    }
}

/// The haptics Apple Watch can play, mirroring `WKHapticType`. Platform neutral, so watch sequences can be
/// compiled and tested anywhere; `wkHapticType` converts on watchOS.
public enum WatchHaptic: String, CaseIterable, Hashable, Sendable {
    /// The lightest tap.
    case click
    /// A single firm tap.
    case start
    /// Two firm taps.
    case stop
    /// Rising taps.
    case directionUp
    /// Falling taps.
    case directionDown
    /// Three quick taps.
    case retry
    /// The success chime.
    case success
    /// The failure buzz.
    case failure
    /// The strong notification tap.
    case notification

    /// A readable name, for example `"Direction up"`.
    public var displayName: String {
        switch self {
        case .click: "Click"
        case .start: "Start"
        case .stop: "Stop"
        case .directionUp: "Direction up"
        case .directionDown: "Direction down"
        case .retry: "Retry"
        case .success: "Success"
        case .failure: "Failure"
        case .notification: "Notification"
        }
    }
}

#if os(watchOS)
extension WatchHaptic {
    /// The matching WatchKit haptic.
    public var wkHapticType: WKHapticType {
        switch self {
        case .click: .click
        case .start: .start
        case .stop: .stop
        case .directionUp: .directionUp
        case .directionDown: .directionDown
        case .retry: .retry
        case .success: .success
        case .failure: .failure
        case .notification: .notification
        }
    }
}
#endif
