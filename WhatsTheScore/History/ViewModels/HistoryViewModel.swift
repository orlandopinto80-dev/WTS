import Combine
import Foundation

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published private(set) var entries: [HistoryMatch]

    init(entries: [HistoryMatch]) {
        self.entries = entries
    }
}
