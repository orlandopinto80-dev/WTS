import Foundation

struct ActiveMatchState: Codable, Equatable {
    enum Phase: String, Codable {
        case inProgress
        case finished
    }

    var matchId: UUID
    var startedAt: Date
    var youScore: Int
    var opponentScore: Int
    var phase: Phase
    var winner: PlayerSide?
    var endedEarly: Bool
    var finishedAt: Date?
    var countdownExpiresAt: Date?

    static func newMatch(now: Date) -> ActiveMatchState {
        ActiveMatchState(
            matchId: UUID(),
            startedAt: now,
            youScore: 0,
            opponentScore: 0,
            phase: .inProgress,
            winner: nil,
            endedEarly: false,
            finishedAt: nil,
            countdownExpiresAt: nil
        )
    }

    var isFinished: Bool {
        phase == .finished
    }

    var hasStarted: Bool {
        youScore > 0 || opponentScore > 0 || isFinished
    }

    func isGamePoint(for side: PlayerSide) -> Bool {
        guard phase == .inProgress else { return false }
        let sideScore = side == .you ? youScore : opponentScore
        let otherScore = side == .you ? opponentScore : youScore
        let nextSideScore = sideScore + 1
        return WinRules.isWinningScore(you: nextSideScore, opponent: otherScore)
    }
}
