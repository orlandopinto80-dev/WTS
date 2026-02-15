import Foundation

struct AppRootStore: Codable, Equatable {
    var activeMatch: ActiveMatchState
    var undoMatch: ActiveMatchState?
    var history: [HistoryMatch]
    var archivedSourceMatchIds: [UUID]

    static func initial(now: Date) -> AppRootStore {
        AppRootStore(
            activeMatch: .newMatch(now: now),
            undoMatch: nil,
            history: [],
            archivedSourceMatchIds: []
        )
    }
}
