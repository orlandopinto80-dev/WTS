import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: HistoryViewModel

    var body: some View {
        List(viewModel.entries) { entry in
            VStack(alignment: .leading, spacing: 4) {
                Text("YOU \(entry.youScore) - \(entry.opponentScore) OPP")
                    .font(.headline)
                Text(entry.endedEarly ? "Ended early" : "Completed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
