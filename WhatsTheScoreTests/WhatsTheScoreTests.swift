import Foundation
import Testing
@testable import WhatsTheScore

struct WhatsTheScoreTests {
    @Test @MainActor
    func winRulesRequireAtLeastElevenAndLeadByTwo() {
        #expect(WinRules.isWinningScore(you: 11, opponent: 9))
        #expect(WinRules.isWinningScore(you: 15, opponent: 13))
        #expect(!WinRules.isWinningScore(you: 10, opponent: 0))
        #expect(!WinRules.isWinningScore(you: 11, opponent: 10))
    }

    @Test @MainActor
    func undoSurvivesRelaunch() throws {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))

        let repoA = makeRepository(filename: filename, clock: clock)
        repoA.addPoint(to: .you)

        let repoB = makeRepository(filename: filename, clock: clock)
        #expect(repoB.store.activeMatch.youScore == 1)
        #expect(!repoB.store.undoStack.isEmpty)

        repoB.undo()

        let repoC = makeRepository(filename: filename, clock: clock)
        #expect(repoC.store.activeMatch.youScore == 0)
        #expect(repoC.store.activeMatch.opponentScore == 0)
        #expect(repoC.store.undoStack.isEmpty)
    }

    @Test @MainActor
    func canUndoMultiplePointsSequentially() {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_050))
        let repo = makeRepository(filename: filename, clock: clock)

        repo.addPoint(to: .you)
        repo.addPoint(to: .you)
        repo.addPoint(to: .you)

        #expect(repo.store.activeMatch.youScore == 3)
        #expect(repo.store.undoStack.count == 3)

        repo.undo()
        #expect(repo.store.activeMatch.youScore == 2)
        repo.undo()
        #expect(repo.store.activeMatch.youScore == 1)
        repo.undo()
        #expect(repo.store.activeMatch.youScore == 0)
    }

    @Test @MainActor
    func finishedCountdownPersistsAndUndoIsAllowedDuringCountdown() throws {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_100))
        let repoA = makeRepository(filename: filename, clock: clock)

        scoreYou(to: 11, in: repoA)

        let expiresAt = try #require(repoA.store.activeMatch.countdownExpiresAt)
        #expect(repoA.store.activeMatch.isFinished)

        let repoB = makeRepository(filename: filename, clock: clock)
        #expect(repoB.store.activeMatch.isFinished)
        #expect(repoB.store.activeMatch.countdownExpiresAt == expiresAt)

        repoB.undo()

        let repoC = makeRepository(filename: filename, clock: clock)
        #expect(repoC.store.activeMatch.phase == .inProgress)
        #expect(repoC.store.activeMatch.youScore == 10)
        #expect(repoC.store.activeMatch.opponentScore == 0)
        #expect(repoC.store.activeMatch.countdownExpiresAt == nil)
        #expect(repoC.store.activeMatch.winner == nil)
    }

    @Test @MainActor
    func expiredCountdownArchivesAndResetsExactlyOnce() {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let start = Date(timeIntervalSince1970: 1_700_000_200)
        let clock = TestClock(now: start)

        let repoA = makeRepository(filename: filename, clock: clock)
        scoreYou(to: 11, in: repoA)
        let sourceMatchId = repoA.store.activeMatch.matchId

        clock.now = start.addingTimeInterval(16)
        repoA.processCountdownExpiry()

        #expect(repoA.store.activeMatch.phase == .inProgress)
        #expect(repoA.store.activeMatch.youScore == 0)
        #expect(repoA.store.history.count == 1)
        #expect(repoA.store.history[0].sourceMatchId == sourceMatchId)

        let repoB = makeRepository(filename: filename, clock: clock)
        repoB.processCountdownExpiry()

        #expect(repoB.store.history.count == 1)
        #expect(repoB.store.archivedSourceMatchIds.count == 1)
    }

    @Test @MainActor
    func earlyEndIsArchivedWithEndedEarlyFlag() {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let start = Date(timeIntervalSince1970: 1_700_000_300)
        let clock = TestClock(now: start)

        let repo = makeRepository(filename: filename, clock: clock)
        repo.addPoint(to: .you)
        repo.addPoint(to: .you)
        repo.addPoint(to: .you)
        repo.addPoint(to: .opponent)

        repo.endGameEarly()

        clock.now = start.addingTimeInterval(16)
        repo.processCountdownExpiry()

        #expect(repo.store.history.count == 1)
        #expect(repo.store.history[0].endedEarly)
        #expect(repo.store.history[0].winner == .you)
    }

    @Test @MainActor
    func archivedMatchIdPreventsDuplicateHistoryIfFinishedStateReappears() throws {
        let filename = uniqueFilename()
        defer { removeStoreFile(filename: filename) }

        let start = Date(timeIntervalSince1970: 1_700_000_400)
        let finished = makeFinishedMatch(start: start)
        let history = HistoryMatch(
            id: UUID(),
            sourceMatchId: finished.matchId,
            startedAt: finished.startedAt,
            endedAt: start.addingTimeInterval(15),
            youScore: finished.youScore,
            opponentScore: finished.opponentScore,
            winner: finished.winner,
            endedEarly: false
        )

        let seeded = AppRootStore(
            activeMatch: finished,
            undoStack: [],
            history: [history],
            archivedSourceMatchIds: [finished.matchId]
        )

        let fileStore = AtomicJSONFileStore<AppRootStore>(filename: filename)
        try fileStore.save(seeded)

        let clock = TestClock(now: start.addingTimeInterval(16))
        let repo = MatchStoreRepository(fileStore: fileStore, now: { clock.now })
        repo.processCountdownExpiry()

        #expect(repo.store.history.count == 1)
        #expect(repo.store.history[0].sourceMatchId == finished.matchId)
        #expect(repo.store.activeMatch.phase == .inProgress)
    }

    @MainActor
    private func makeRepository(filename: String, clock: TestClock) -> MatchStoreRepository {
        MatchStoreRepository(
            fileStore: AtomicJSONFileStore(filename: filename),
            now: { clock.now }
        )
    }

    @MainActor
    private func scoreYou(to points: Int, in repository: MatchStoreRepository) {
        for _ in 0..<points {
            repository.addPoint(to: .you)
        }
    }

    private func makeFinishedMatch(start: Date) -> ActiveMatchState {
        var state = ActiveMatchState.newMatch(now: start)
        for _ in 0..<11 {
            state = MatchTransitionEngine.applyPoint(to: state, scoring: .you, now: start)
        }
        return state
    }

    private func uniqueFilename() -> String {
        "RootStoreTests-\(UUID().uuidString).json"
    }

    private func removeStoreFile(filename: String) {
        let baseDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let fileURL = baseDirectory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)
    }
}

private final class TestClock {
    var now: Date

    init(now: Date) {
        self.now = now
    }
}
