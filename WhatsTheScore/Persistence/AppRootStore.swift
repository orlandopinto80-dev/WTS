import Foundation

struct AppRootStore: Codable, Equatable {
    var activeMatch: ActiveMatchState
    var undoStack: [ActiveMatchState]
    var history: [HistoryMatch]
    var archivedSourceMatchIds: [UUID]

    static func initial(now: Date) -> AppRootStore {
        AppRootStore(
            activeMatch: .newMatch(now: now),
            undoStack: [],
            history: [],
            archivedSourceMatchIds: []
        )
    }

    private enum CodingKeys: String, CodingKey {
        case activeMatch
        case undoStack
        case undoMatch
        case history
        case archivedSourceMatchIds
    }

    init(activeMatch: ActiveMatchState, undoStack: [ActiveMatchState], history: [HistoryMatch], archivedSourceMatchIds: [UUID]) {
        self.activeMatch = activeMatch
        self.undoStack = undoStack
        self.history = history
        self.archivedSourceMatchIds = archivedSourceMatchIds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        activeMatch = try container.decode(ActiveMatchState.self, forKey: .activeMatch)
        if let stack = try container.decodeIfPresent([ActiveMatchState].self, forKey: .undoStack) {
            undoStack = stack
        } else if let legacyUndo = try container.decodeIfPresent(ActiveMatchState.self, forKey: .undoMatch) {
            undoStack = [legacyUndo]
        } else {
            undoStack = []
        }
        history = try container.decodeIfPresent([HistoryMatch].self, forKey: .history) ?? []
        archivedSourceMatchIds = try container.decodeIfPresent([UUID].self, forKey: .archivedSourceMatchIds) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(activeMatch, forKey: .activeMatch)
        try container.encode(undoStack, forKey: .undoStack)
        try container.encode(history, forKey: .history)
        try container.encode(archivedSourceMatchIds, forKey: .archivedSourceMatchIds)
    }
}
