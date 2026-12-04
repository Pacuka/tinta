import ActivityKit
import WidgetKit
import Foundation

public struct LiveActivitiesAppAttributes: ActivityAttributes, Identifiable {
    public typealias LiveDeliveryData = ContentState
    public struct ContentState: Codable, Hashable {
        var color: String
        var icon: String
        var index: String
        var title: String
        var subtitle: String
        var description: String
        var startDate: Date
        var endDate: Date
        var date: ClosedRange<Date>
        var nextSubject: String
        var nextRoom: String
        /// "Ezután még 3 óra" style line; optional so older states decode.
        var remaining: String? = nil
    }

    public var id = UUID()
}

@available(iOS 16.2, *)
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    var currentActivity: Activity<LiveActivitiesAppAttributes>?

    class func create(completion: @escaping (Bool) -> Void) {
        Task {
            isCleaningUpOldActivities = true
            for activity in Activity<LiveActivitiesAppAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
            isCleaningUpOldActivities = false

            do {
                let contentState = LiveActivitiesAppAttributes.ContentState(
                    color: globalLessonData.color,
                    icon: globalLessonData.icon,
                    index: globalLessonData.index,
                    title: globalLessonData.title,
                    subtitle: globalLessonData.subtitle,
                    description: globalLessonData.description,
                    startDate: globalLessonData.startDate,
                    endDate: globalLessonData.endDate,
                    date: globalLessonData.date,
                    nextSubject: globalLessonData.nextSubject,
                    nextRoom: globalLessonData.nextRoom,
                    remaining: globalLessonData.remaining
                )

                let activityContent = ActivityContent(
                    state: contentState,
                    staleDate: globalLessonData.endDate,
                    relevanceScore: 0
                )

                let activity = try Activity<LiveActivitiesAppAttributes>.request(
                    attributes: LiveActivitiesAppAttributes(),
                    content: activityContent,
                    // No push: sideloaded builds (AltStore, free Apple ID)
                    // have no aps-environment entitlement, and requesting a
                    // push token makes the whole request fail there. The app
                    // updates the activity itself (foreground + background
                    // fetch); see livecard.swift for the stale fallback.
                    pushType: nil
                )

                activityID = activity.id
                print("Live Activity létrehozva. Azonosító: \(activity.id)")

                completion(true)

                Task { await monitorActivityState(activity: activity) }

            } catch {
                print("Hiba történt a Live Activity létrehozásakor: \(error)")
                completion(false)
            }
        }
    }

    private class func monitorActivityState(activity: Activity<LiveActivitiesAppAttributes>) async {
        for await state in activity.activityStateUpdates {
            if state == .dismissed || state == .ended {
                if isCleaningUpOldActivities {
                    print("Live Activity ended during cleanup - ignoring dismiss")
                    break
                }
                print("Live Activity dismissed/ended by user or system")
                activityID = nil
                activityPushToken = nil
                NotificationCenter.default.post(
                    name: NSNotification.Name("LiveActivityDismissed"),
                    object: nil
                )
                await activity.end(nil, dismissalPolicy: .immediate)
                break
            }
        }
    }

    class func update() {
        Task {
            for activity in Activity<LiveActivitiesAppAttributes>.activities {
                let contentState = LiveActivitiesAppAttributes.ContentState(
                    color: globalLessonData.color,
                    icon: globalLessonData.icon,
                    index: globalLessonData.index,
                    title: globalLessonData.title,
                    subtitle: globalLessonData.subtitle,
                    description: globalLessonData.description,
                    startDate: globalLessonData.startDate,
                    endDate: globalLessonData.endDate,
                    date: globalLessonData.date,
                    nextSubject: globalLessonData.nextSubject,
                    nextRoom: globalLessonData.nextRoom,
                    remaining: globalLessonData.remaining
                )

                let activityContent = ActivityContent(
                    state: contentState,
                    staleDate: globalLessonData.endDate,
                    relevanceScore: 0
                )

                await activity.update(activityContent)
                activityID = activity.id
                print("Live Activity frissítve. Azonosító: \(activity.id)")
            }
        }
    }

    class func stop() {
        if activityID != "" {
            Task {
                for activity in Activity<LiveActivitiesAppAttributes>.activities {
                    let contentState = LiveActivitiesAppAttributes.ContentState(
                        color: globalLessonData.color,
                        icon: globalLessonData.icon,
                        index: globalLessonData.index,
                        title: globalLessonData.title,
                        subtitle: globalLessonData.subtitle,
                        description: globalLessonData.description,
                        startDate: globalLessonData.startDate,
                        endDate: globalLessonData.endDate,
                        date: globalLessonData.date,
                        nextSubject: globalLessonData.nextSubject,
                        nextRoom: globalLessonData.nextRoom,
                        remaining: globalLessonData.remaining
                    )

                    await activity.end(
                        ActivityContent(state: contentState, staleDate: Date.distantFuture),
                        dismissalPolicy: .immediate
                    )
                }
                activityID = nil
                activityPushToken = nil
                print("Live Activity sikeresen leállítva")
            }
        }
    }

    class func isRunning(_ activityID: String) -> Bool {
        for activity in Activity<LiveActivitiesAppAttributes>.activities {
            if activity.id == activityID {
                return true
            }
        }
        return false
    }
}
