import SwiftUI

struct ActiveMatchView: View {
    @ObservedObject var viewModel: ActiveMatchViewModel

    @State private var showEndEarlyConfirmation = false
    @State private var showHistory = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                backgroundColor
                    .ignoresSafeArea()

                VStack(spacing: 10) {
                    scoreZone(
                        title: "YOU",
                        score: viewModel.activeMatch.youScore,
                        side: .you
                    )
                    .frame(height: (geometry.size.height - 120) / 2)

                    if isDeuce {
                        Text("DEUCE")
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.orange)
                            .clipShape(Capsule())
                    }

                    scoreZone(
                        title: "OPP",
                        score: viewModel.activeMatch.opponentScore,
                        side: .opponent
                    )
                    .frame(height: (geometry.size.height - 120) / 2)

                    controlRow
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 12)

                VStack {
                    HStack {
                        Spacer()
                        Button("History \(viewModel.historyCount)") {
                            showHistory = true
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)

                if viewModel.isFinished {
                    Text("Game Finished · \(viewModel.countdownSeconds)s")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .contentShape(Rectangle())
        .highPriorityGesture(
            DragGesture(minimumDistance: 35)
                .onEnded { value in
                    if value.translation.height > 80, viewModel.canUndo {
                        viewModel.undo()
                    }
                }
        )
        .alert("End Game Early?", isPresented: $showEndEarlyConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("End", role: .destructive) {
                viewModel.endGameEarly()
            }
        } message: {
            Text("This will finish the current game and start the 15-second reset countdown.")
        }
        .sheet(isPresented: $showHistory) {
            NavigationStack {
                HistoryView(viewModel: HistoryViewModel(entries: viewModel.historyEntries))
                    .navigationTitle("History")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                showHistory = false
                            }
                        }
                    }
            }
        }
        .keepAwake(viewModel.shouldKeepScreenAwake)
    }

    private var backgroundColor: Color {
        if viewModel.isFinished {
            return Color(red: 0.03, green: 0.08, blue: 0.04)
        }
        if isDeuce {
            return Color(red: 0.20, green: 0.08, blue: 0.02)
        }
        if viewModel.activeMatch.youScore == 9 && viewModel.activeMatch.opponentScore == 9 {
            return Color(red: 0.10, green: 0.10, blue: 0.10)
        }
        return .black
    }

    private var isDeuce: Bool {
        viewModel.activeMatch.youScore >= 10 &&
        viewModel.activeMatch.opponentScore >= 10 &&
        viewModel.activeMatch.youScore == viewModel.activeMatch.opponentScore &&
        !viewModel.isFinished
    }

    @ViewBuilder
    private func scoreZone(title: String, score: Int, side: PlayerSide) -> some View {
        let isWinningSide = viewModel.activeMatch.winner == side
        let isGamePoint = viewModel.activeMatch.isGamePoint(for: side)

        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))

            Text("\(score)")
                .font(.system(size: 132, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(isWinningSide ? Color.green : Color.white)

            if isGamePoint && !viewModel.isFinished {
                Text("GAME POINT")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.yellow)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(zoneBackground(isWinningSide: isWinningSide, isGamePoint: isGamePoint))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 2)
        )
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onEnded { value in
                    guard !viewModel.isFinished else { return }
                    let isTap = abs(value.translation.width) < 8 && abs(value.translation.height) < 8
                    if isTap {
                        viewModel.addPoint(to: side)
                    }
                }
        )
    }

    private func zoneBackground(isWinningSide: Bool, isGamePoint: Bool) -> Color {
        if isWinningSide {
            return Color.green.opacity(0.18)
        }
        if viewModel.isFinished {
            return Color.white.opacity(0.05)
        }
        if isGamePoint {
            return Color.yellow.opacity(0.14)
        }
        return Color.white.opacity(0.08)
    }

    private var controlRow: some View {
        HStack(spacing: 10) {
            Button("Start Next Game") {
                viewModel.startNextGame()
            }
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(viewModel.isFinished ? Color.white : Color.white.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(!viewModel.isFinished)

            Button("End Game Early") {
                showEndEarlyConfirmation = true
            }
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(viewModel.isFinished ? Color.white.opacity(0.10) : Color.red.opacity(0.78))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(viewModel.isFinished)
        }
    }
}
