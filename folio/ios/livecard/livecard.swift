import ActivityKit
import WidgetKit
import SwiftUI

@main
struct Widgets: WidgetBundle {
  var body: some Widget {
      if #available(iOS 16.2, *) {
          LiveCardWidget()
    }
  }
}

// text contrast background
extension Text {
    func getContrastText(backgroundColor: Color) -> some View {
        var r, g, b, a: CGFloat
        (r, g, b, a) = (0, 0, 0, 0)
        UIColor(backgroundColor).getRed(&r, green: &g, blue: &b, alpha: &a)
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return  luminance < 0.6 ? self.foregroundColor(.white) : self.foregroundColor(.black)
    }
}

// Color Converter
extension Color {
    init(hex: String, alpha: Double = 1.0) {
        var hexValue = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        if hexValue.hasPrefix("#") {
            hexValue.remove(at: hexValue.startIndex)
        }

        var rgbValue: UInt64 = 0
        Scanner(string: hexValue).scanHexInt64(&rgbValue)

        let red = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let green = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let blue = Double(rgbValue & 0x0000FF) / 255.0

        self.init(
            .sRGB,
            red: red,
            green: green,
            blue: blue,
            opacity: alpha
        )
    }

    /// Relative luminance (0 = black, 1 = white) of a "#RRGGBB" string.
    static func luminance(hex: String) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(Color(hex: hex)).getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    /// The theme colour for a small accent (icon) on the Lock Screen glass,
    /// or the system primary style when the colour is too dark or too light
    /// to stand out on both a light and a dark wallpaper.
    static func lockScreenAccent(hex: String) -> AnyShapeStyle {
        let l = luminance(hex: hex)
        if hex == "#676767" || l < 0.25 || l > 0.85 {
            return AnyShapeStyle(.primary)
        }
        return AnyShapeStyle(Color(hex: hex))
    }
}

typealias LiveState = LiveActivitiesAppAttributes.ContentState

/// What the card shows, derived once from the state so the Lock Screen and
/// the Dynamic Island word things the same way.
struct LiveCardText {
    let state: LiveState

    var isBeforeFirstLesson: Bool { state.title.contains("Az első órádig") }
    var isBreak: Bool { state.title == "Szünet" }

    var hasNextLesson: Bool {
        !state.nextSubject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var remaining: String {
        (state.remaining ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// "Fizika - 122", or just the subject when there is no room.
    var nextLessonLine: String {
        if state.nextRoom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return state.nextSubject
        }
        return "\(state.nextSubject) - \(state.nextRoom)"
    }

    /// "2. Matematika" (the index from Dart already ends with ". ").
    var lessonTitle: String {
        let index = state.index.trimmingCharacters(in: .whitespaces)
        return index.isEmpty ? state.title : "\(index) \(state.title)"
    }

    func isEnded(stale: Bool) -> Bool {
        stale || state.endDate <= Date()
    }
}

/// The Lock Screen / notification banner card. Takes the plain state (not the
/// ActivityKit context) so a test app can render it in a normal window.
struct LockScreenCardView: View {
    let state: LiveState
    let isStale: Bool

    private var text: LiveCardText { LiveCardText(state: state) }

    private var countdownFont: Font {
        // h:mm:ss needs more space than mm:ss
        let remaining = max(0, state.endDate.timeIntervalSinceNow)
        return remaining >= 3600 ? .title3 : .title2
    }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            // Ikon
            Image(systemName: state.icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 28, height: 28)
                .foregroundStyle(Color.lockScreenAccent(hex: state.color))
                .padding(.leading, 16)

            VStack(alignment: .leading, spacing: 3) {
                // Jelenlegi óra
                if text.isBeforeFirstLesson {
                    Text(state.title)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(2)
                } else if text.isBreak {
                    Text(state.title)
                        .font(.system(size: 15, weight: .bold))
                } else {
                    Text(state.subtitle.isEmpty
                         ? text.lessonTitle
                         : "\(text.lessonTitle) - \(state.subtitle)")
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(2)
                }

                // Leírás
                if !state.description.isEmpty {
                    Text(state.description)
                        .font(.system(size: 13))
                        .lineLimit(text.remaining.isEmpty ? 2 : 1)
                        .foregroundStyle(.secondary)
                }

                // Következő óra
                if text.hasNextLesson {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(text.nextLessonLine)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(state.description.isEmpty ? 2 : 1)
                    }
                } else {
                    Text("Ez az utolsó óra! Kitartást!")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }

                // Hány óra van még hátra
                if !text.remaining.isEmpty {
                    Text(text.remaining)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .layoutPriority(0)

            Spacer(minLength: 4)

            // Visszaszámláló
            if text.isEnded(stale: isStale) {
                // Without push nothing advances the card while the app is
                // closed: tapping it opens Tinta, which updates it.
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Vége")
                        .font(.headline)
                        .lineLimit(1)
                    Text("Koppints a frissítéshez")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 86, maxWidth: 100, alignment: .trailing)
                .minimumScaleFactor(0.75)
                .layoutPriority(1)
                .padding(.trailing, 16)
            } else {
                Text(timerInterval: state.date, countsDown: true)
                    .multilineTextAlignment(.trailing)
                    .frame(minWidth: 86, maxWidth: 100, alignment: .trailing)
                    .font(countdownFont)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .layoutPriority(1)
                    .padding(.trailing, 16)
            }
        }
        // Text uses the system styles: iOS keeps .primary/.secondary
        // readable on the Lock Screen glass in light and dark, whatever the
        // wallpaper. The theme colour (often very dark, e.g. dark green) made
        // the text vanish on a dark wallpaper, so it is only on the icon now.
        .foregroundStyle(.primary)
    }
}

struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<LiveActivitiesAppAttributes>

    var body: some View {
        LockScreenCardView(state: context.state, isStale: context.isStale)
            .activityBackgroundTint(Color.clear)
    }
}

/// Progress ring with the subject icon in the middle.
struct LessonRing: View {
    let state: LiveState
    let size: CGFloat
    let iconSize: CGFloat

    var body: some View {
        ProgressView(
            timerInterval: state.date,
            countsDown: true,
            label: { EmptyView() },
            currentValueLabel: {
                Image(systemName: state.icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
            }
        )
        .progressViewStyle(.circular)
        .frame(width: size, height: size)
    }
}

// MARK: Dynamic Island, expanded

struct ExpandedCenterView: View {
    let state: LiveState

    private var text: LiveCardText { LiveCardText(state: state) }

    private var headline: String {
        if text.isBeforeFirstLesson { return "Az első órád" }
        if text.isBreak { return "Szünet" }
        return text.lessonTitle
    }

    private var detail: String {
        if text.isBeforeFirstLesson { return state.nextSubject }
        if text.isBreak { return state.description }
        return state.subtitle
    }

    var body: some View {
        VStack(spacing: 2) {
            Text(headline)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if !detail.isEmpty {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct ExpandedBottomView: View {
    let state: LiveState

    private var text: LiveCardText { LiveCardText(state: state) }

    var body: some View {
        VStack(spacing: 2) {
            if text.isBeforeFirstLesson {
                // The subject is already in the centre; only the room here.
                if !state.nextRoom.trimmingCharacters(in: .whitespaces).isEmpty {
                    HStack(spacing: 4) {
                        Text("Terem:")
                            .foregroundStyle(.secondary)
                        Text(state.nextRoom)
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
            } else if text.hasNextLesson {
                HStack(spacing: 4) {
                    Text("Következő:")
                        .foregroundStyle(.secondary)
                    Text(text.nextLessonLine)
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            } else {
                Text("Ez az utolsó óra! Kitartást!")
                    .font(.subheadline)
                    .lineLimit(1)
            }
            if !text.remaining.isEmpty {
                Text(text.remaining)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
    }
}

struct CountdownOrEnded: View {
    let state: LiveState
    let isStale: Bool
    let font: Font
    let width: CGFloat

    var body: some View {
        Group {
            if LiveCardText(state: state).isEnded(stale: isStale) {
                Text("Vége")
            } else {
                Text(timerInterval: state.date, countsDown: true)
                    .monospacedDigit()
            }
        }
        .font(font)
        .multilineTextAlignment(.center)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: width)
    }
}

@available(iOSApplicationExtension 16.2, *)
struct LiveCardWidget: Widget {
    var body: some WidgetConfiguration {
        /// Live Activity Notification
        ActivityConfiguration(for: LiveActivitiesAppAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
            /// Dynamic Island
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    LessonRing(state: context.state, size: 44, iconSize: 20)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownOrEnded(state: context.state, isStale: context.isStale,
                                     font: .title3, width: 72)
                        .frame(height: 44)
                }
                DynamicIslandExpandedRegion(.center) {
                    ExpandedCenterView(state: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedBottomView(state: context.state)
                        .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: context.state.icon)
            } compactTrailing: {
                CountdownOrEnded(state: context.state, isStale: context.isStale,
                                 font: .caption2, width: 52)
            } minimal: {
                LessonRing(state: context.state, size: 22, iconSize: 12)
            }
            .keylineTint(
                context.state.color != "#676767"
                ? Color(hex: context.state.color)
                : Color.clear
            )
        }
    }
}
