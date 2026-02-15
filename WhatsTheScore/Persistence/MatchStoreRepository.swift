import Foundation

@MainActor
final class MatchStoreRepository {
    private static let maxUndoDepth = 100

    private let fileStore: AtomicJSONFileStore<AppRootStore>
    private let now: () -> Date

    private(set) var store: AppRootStore

    init(
        fileStore: AtomicJSONFileStore<AppRootStore> = AtomicJSONFileStore(filename: "RootStore.json"),
        now: @escaping () -> Date = Date.init
    ) {
        self.fileStore = fileStore
        self.now = now

        do {
            if let loaded = try fileStore.load() {
                self.store = loaded
            } else {
                let initial = AppRootStore.initial(now: now())
                try fileStore.save(initial)
                self.store = initial
            }
        } catch {
            // Crash-safety policy: persistence is mandatory. Running with unknown
            // durability would violate invariants, so fail fast.
            fatalError("Failed to initialize persistent store: \(error)")
        }
    }

    func addPoint(to side: PlayerSide) {
        mutate { state, timestamp in
            let previous = state.activeMatch
            let next = MatchTransitionEngine.applyPoint(to: previous, scoring: side, now: timestamp)
            guard next != previous else { return }
            pushUndo(previous, into: &state)
            state.activeMatch = next
        }
    }

    func endGameEarly() {
        mutate { state, timestamp in
            let previous = state.activeMatch
            let next = MatchTransitionEngine.endEarly(previous, now: timestamp)
            guard next != previous else { return }
            pushUndo(previous, into: &state)
            state.activeMatch = next
        }
    }

    func undo() {
        mutate { state, _ in
            guard let undo = state.undoStack.popLast() else { return }
            state.activeMatch = undo
        }
    }

    func startNextGame() {
        mutate { state, timestamp in
            guard state.activeMatch.isFinished else { return }
            archiveIfNeeded(state: &state, source: state.activeMatch, endedAt: timestamp)
            pushUndo(state.activeMatch, into: &state)
            state.activeMatch = .newMatch(now: timestamp)
        }
    }

    func processCountdownExpiry() {
        mutate { state, timestamp in
            guard state.activeMatch.isFinished else { return }
            guard let expiresAt = state.activeMatch.countdownExpiresAt, expiresAt <= timestamp else { return }

            archiveIfNeeded(state: &state, source: state.activeMatch, endedAt: expiresAt)
            state.activeMatch = .newMatch(now: timestamp)
            state.undoStack = []
        }
    }

    func secondsRemaining(now: Date) -> Int {
        guard let expiry = store.activeMatch.countdownExpiresAt else { return 0 }
        return max(0, Int(ceil(expiry.timeIntervalSince(now))))
    }

    private func mutate(_ transform: (inout AppRootStore, Date) -> Void) {
        var candidate = store
        let timestamp = now()
        transform(&candidate, timestamp)

        guard candidate != store else { return }

        do {
            // Crash-safety: write one atomic root blob containing active/undo/history,
            // so every mutation is durable as a single unit and never torn.
            try fileStore.save(candidate)
            store = candidate
        } catch {
            // Crash-safety policy: if we cannot persist a mutation, continuing would
            // allow in-memory state to diverge from durable state.
            fatalError("Failed to persist root store: \(error)")
        }
    }

    private func archiveIfNeeded(state: inout AppRootStore, source: ActiveMatchState, endedAt: Date) {
        guard source.isFinished else { return }
        guard state.archivedSourceMatchIds.contains(source.matchId) == false else { return }

        let entry = HistoryMatch(
            id: UUID(),
            sourceMatchId: source.matchId,
            startedAt: source.startedAt,
            endedAt: endedAt,
            youScore: source.youScore,
            opponentScore: source.opponentScore,
            winner: source.winner,
            endedEarly: source.endedEarly
        )

        state.history.insert(entry, at: 0)
        state.archivedSourceMatchIds.append(source.matchId)
    }

    private func pushUndo(_ snapshot: ActiveMatchState, into state: inout AppRootStore) {
        state.undoStack.append(snapshot)
        if state.undoStack.count > Self.maxUndoDepth {
            state.undoStack.removeFirst(state.undoStack.count - Self.maxUndoDepth)
        }
    }
}
