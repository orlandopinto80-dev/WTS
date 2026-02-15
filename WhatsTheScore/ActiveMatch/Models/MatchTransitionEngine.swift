import Foundation

enum MatchTransitionEngine {
    static let finishCountdownSeconds: TimeInterval = 15

    static func applyPoint(to state: ActiveMatchState, scoring side: PlayerSide, now: Date) -> ActiveMatchState {
        guard state.phase == .inProgress else { return state }

        var next = state
        switch side {
        case .you:
            next.youScore += 1
        case .opponent:
            next.opponentScore += 1
        }

        if WinRules.isWinningScore(you: next.youScore, opponent: next.opponentScore) {
            next = finish(state: next, winner: .you, endedEarly: false, now: now)
        } else if WinRules.isWinningScore(you: next.opponentScore, opponent: next.youScore) {
            next = finish(state: next, winner: .opponent, endedEarly: false, now: now)
        }

        return next
    }

    static func endEarly(_ state: ActiveMatchState, now: Date) -> ActiveMatchState {
        guard state.phase == .inProgress else { return state }

        let winner: PlayerSide?
        if state.youScore > state.opponentScore {
            winner = .you
        } else if state.opponentScore > state.youScore {
            winner = .opponent
        } else {
            winner = nil
        }

        return finish(state: state, winner: winner, endedEarly: true, now: now)
    }

    private static func finish(state: ActiveMatchState, winner: PlayerSide?, endedEarly: Bool, now: Date) -> ActiveMatchState {
        var next = state
        next.phase = .finished
        next.winner = winner
        next.endedEarly = endedEarly
        next.finishedAt = now
        next.countdownExpiresAt = now.addingTimeInterval(finishCountdownSeconds)
        return next
    }
}
