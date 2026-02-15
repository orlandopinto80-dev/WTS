import Foundation

enum WinRules {
    static func isWinningScore(you: Int, opponent: Int) -> Bool {
        you >= 11 && (you - opponent) >= 2
    }
}
