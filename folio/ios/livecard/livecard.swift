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

struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<LiveActivitiesAppAttributes>

    private var isExpired: Bool {
        context.state.endDate <= Date()
    }

    private var hasNextLesson: Bool {
        !context.state.nextSubject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var nextLessonLine: String {
        if context.state.nextRoom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return context.state.nextSubject
        }

        return "\(context.state.nextSubject) - \(context.state.nextRoom)"
    }

    private var countdownFont: Font {
        // h:mm:ss needs more space than mm:ss
        let remaining = max(0, context.state.endDate.timeIntervalSinceNow)
        return remaining >= 3600 ? .title3 : .title2
    }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            // Ikon
            Image(systemName: context.state.icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 28, height: 28)
                .foregroundStyle(Color.lockScreenAccent(hex: context.state.color))
                .padding(.leading, 16)

            VStack(alignment: .leading, spacing: 3) {
                // Jelenlegi óra
                if context.state.title.contains("Az első órádig") {
                    Text(context.state.title)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(2)
                } else if context.state.title == "Szünet" {
                    Text(context.state.title)
                        .font(.system(size: 15, weight: .bold))
                } else {
                    Text("\(context.state.index) \(context.state.title) - \(context.state.subtitle)")
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(2)
                }

                // Leírás
                if !context.state.description.isEmpty {
                    Text(context.state.description)
                        .font(.system(size: 13))
                        .lineLimit(2)
                        .foregroundStyle(.secondary)
                }

                // Következő óra
                if hasNextLesson {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(nextLessonLine)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Ez az utolsó óra! Kitartást!")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .layoutPriority(0)

            Spacer(minLength: 4)

            // Visszaszámláló
            if isExpired || context.isStale {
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
                Text(timerInterval: context.state.date, countsDown: true)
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
//        .activityBackgroundTint(
//            context.state.color != "#676767"
//            ? Color(hex: context.state.color)
//            : Color.clear
//        )
        .activityBackgroundTint(
          Color.clear
        )
        // Text uses the system styles: iOS keeps .primary/.secondary
        // readable on the Lock Screen glass in light and dark, whatever the
        // wallpaper. The theme colour (often very dark, e.g. dark green) made
        // the text vanish on a dark wallpaper, so it is only on the icon now.
        .foregroundStyle(.primary)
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

            /// Expanded
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack {
                        Spacer()
                        ProgressView(
                            timerInterval: context.state.date,
                            countsDown: true,
                            label: {
                                Image(systemName: context.state.icon)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: CGFloat(32), height: CGFloat(32))
                            },
                            currentValueLabel: {
                                Image(systemName: context.state.icon)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: CGFloat(32), height: CGFloat(32))
                            }
                        ).progressViewStyle(.circular)
                    }
                }
              DynamicIslandExpandedRegion(.center) {
                VStack(alignment: .center) {
                  // Első óra előtti expanded DynamicIsland
                  if(context.state.title.contains("Az első órádig")) {
                    Text("Az első órád:")
                      .font(.body)
                      .bold()
                      .padding(.trailing, -15)
                    MultilineTextView(text: "\(context.state.nextSubject)", limit: 25)
                      .font(.body)
                      .padding(.trailing, -25)
                    
                    Text("Ebben a teremben:")
                      .font(.body)
                      .bold()
                      .padding(.leading, 15)
                    Text(context.state.nextRoom)
                      .font(.body)
                      .padding(.leading, 15)
                  } else if(context.state.title == "Szünet") {
                    // Amikor szünet van, expanded DynamicIsland
                    Text(context.state.title)
                      .lineLimit(1)
                      .font(.body)
                      .bold()
                      .padding(.leading, 15)
                    
                    Spacer(minLength: 5)
                    Text("Következő óra és terem:")
                      .font(.system(size: 13))
                      .padding(.leading, 25)
                    Text(context.state.nextSubject)
                      .font(.caption)
                      .padding(.leading, 15)
                    Text(context.state.nextRoom)
                      .font(.caption2)
                      .padding(.leading, 15)
                    
                  } else {
                    // Amikor óra van, expanded DynamicIsland
                    MultilineTextView(text: "\(context.state.index) \(context.state.title) - \(context.state.subtitle)", limit: 25)
                      .lineLimit(1)
                      .font(.body)
                      .bold()
                      .padding(.trailing, -35)
                    
                    Spacer(minLength: 2)
                    
                    if(!context.state.nextSubject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                      Text("Következő óra és terem:")
                        .font(.system(size: 14))
                        .padding(.trailing, -45)
                      Spacer(minLength: 2)

                      let nextLessonLine = context.state.nextRoom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? context.state.nextSubject
                        : "\(context.state.nextSubject) - \(context.state.nextRoom)"

                      Text(nextLessonLine)
                        .modifier(DynamicFontSizeModifier(text: nextLessonLine))
                        .padding(.trailing, 35)
                    } else {
                      Text("Ez az utolsó óra! Kitartást!")
                        .font(.system(size: 14))
                        .padding(.trailing, -30)
                    }
                  }
                  
                  
                }.padding(EdgeInsets(top: 0.0, leading: 5.0, bottom: 0.0, trailing: 0.0))
                
              }

                /// Compact
        } compactLeading: {
                  Image(systemName: context.state.icon)
            }
        compactTrailing: {
            if context.state.endDate <= Date() {
                Text("Vége")
                    .multilineTextAlignment(.center)
                    .frame(width: 52)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text(timerInterval: context.state.date, countsDown: true)
                    .multilineTextAlignment(.center)
                    .frame(width: 52)
                    .font(.caption2)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            /// Collapsed
        } minimal: {
            VStack(alignment: .center, content: {
                ProgressView(
                    timerInterval: context.state.date,
                    countsDown: true,
                    label: {
                        Image(systemName: context.state.icon)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: CGFloat(12), height: CGFloat(12))
                    },
                    currentValueLabel: {
                        Image(systemName: context.state.icon)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: CGFloat(12), height: CGFloat(12))
                    }
                ).progressViewStyle(.circular)
            })
        }
        .keylineTint(
            context.state.color != "#676767"
            ? Color(hex: context.state.color)
            : Color.clear
           )
        }
    }
}

struct MultilineTextView: View {
    var text: String
    var limit: Int = 20 // default is 20 character

    var body: some View {
        let words = text.split(separator: " ")
        var currentLine = ""
        var lines: [String] = []

        for word in words {
            if (currentLine.count + word.count + 1) > limit {
                lines.append(currentLine)
                currentLine = ""
            }
            if !currentLine.isEmpty {
                currentLine += " "
            }
            currentLine += word
        }
        if !currentLine.isEmpty {
            lines.append(currentLine)
        }

        return VStack(alignment: .center) {
            ForEach(lines, id: \.self) { line in
                Text(line)
            }
          Spacer(minLength: 1)
        }
    }
}

struct DynamicFontSizeModifier: ViewModifier {
    var text: String

    func body(content: Content) -> some View {
        content
            .font(.system(size: fontSize(for: text)))
    }

    private func fontSize(for text: String) -> CGFloat {
        let length = text.count
        if length < 10 {
            return 12
        } else if length < 20 {
            return 12
        } else {
            return 11
        }
    }
}

struct LiveCardWidget_Previews: PreviewProvider {

    static let attributes = LiveActivitiesAppAttributes()
    
    static let duringLessonExmaple = LiveActivitiesAppAttributes.ContentState(
      color: "#FF5733",
      icon: "bell",
      index: "1.",
      title: "Math Class",
      subtitle: "101",
      description: "Algebra lesson",
      startDate: Date(),
      endDate: Date().addingTimeInterval(3000),
      date: Date()...Date().addingTimeInterval(3000), // 50 minutes later
      nextSubject: "Physics",
      nextRoom: "102"
    )
  
    static let inBreak = LiveActivitiesAppAttributes.ContentState(
      color: "#FF5733",
      icon: "house",
      index: "",
      title: "Szünet",
      subtitle: "Menj a(z) 122 terembe.",
      description: "",
      startDate: Date(),
      endDate: Date().addingTimeInterval(3000),
      date: Date()...Date().addingTimeInterval(3000), // 50 minutes later
      nextSubject: "Physics",
      nextRoom: "122"
    )
  
    static let lastLesson = LiveActivitiesAppAttributes.ContentState(
      color: "#00ff00",
      icon: "bell",
      index: "6.",
      title: "Math Class",
      subtitle: "",
      description: "Lorem Ipsum",
      startDate: Date(),
      endDate: Date().addingTimeInterval(3000),
      date: Date()...Date().addingTimeInterval(3000), // 50 minutes later
      nextSubject: "",
      nextRoom: ""
    )

    static var previews: some View {
      // Dynamic Island Compact
      Group {
        attributes
          .previewContext(duringLessonExmaple, viewKind: .dynamicIsland(.compact))
          .previewDisplayName("During Lesson")
        attributes
          .previewContext(inBreak, viewKind: .dynamicIsland(.compact))
          .previewDisplayName("In Break")
        attributes
          .previewContext(lastLesson, viewKind: .dynamicIsland(.compact))
          .previewDisplayName("During Last Lesson")
      }
    }
    
}
