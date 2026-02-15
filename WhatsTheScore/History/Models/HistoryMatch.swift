import Foundation

struct HistoryMatch: Codable, Identifiable, Equatable {
    let id: UUID
    let sourceMatchId: UUID
    let startedAt: Date
    let endedAt: Date
    let youScore: Int
    let opponentScore: Int
    let winner: PlayerSide?
    let endedEarly: Bool
}
