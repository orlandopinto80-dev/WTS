import Combine
import Foundation

@MainActor
final class ActiveMatchViewModel: ObservableObject {
    @Published private(set) var activeMatch: ActiveMatchState
    @Published private(set) var canUndo: Bool
    @Published private(set) var historyCount: Int
    @Published private(set) var historyEntries: [HistoryMatch]
    @Published private(set) var countdownSeconds: Int

    private let repository: MatchStoreRepository
    private var timerCancellable: AnyCancellable?

    init(repository: MatchStoreRepository) {
        self.repository = repository
        self.activeMatch = repository.store.activeMatch
        self.canUndo = !repository.store.undoStack.isEmpty
        self.historyCount = repository.store.history.count
        self.historyEntries = repository.store.history
        self.countdownSeconds = repository.secondsRemaining(now: Date())

        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }

        tick()
    }

    var isFinished: Bool {
        activeMatch.isFinished
    }

    var shouldKeepScreenAwake: Bool {
        activeMatch.hasStarted
    }

    func addPoint(to side: PlayerSide) {
        repository.addPoint(to: side)
        syncFromStore()
    }

    func undo() {
        repository.undo()
        syncFromStore()
    }

    func endGameEarly() {
        repository.endGameEarly()
        syncFromStore()
    }

    func startNextGame() {
        repository.startNextGame()
        syncFromStore()
    }

    func tick() {
        repository.processCountdownExpiry()
        syncFromStore()
    }

    private func syncFromStore() {
        activeMatch = repository.store.activeMatch
        canUndo = !repository.store.undoStack.isEmpty
        historyCount = repository.store.history.count
        historyEntries = repository.store.history
        countdownSeconds = repository.secondsRemaining(now: Date())
    }
}
