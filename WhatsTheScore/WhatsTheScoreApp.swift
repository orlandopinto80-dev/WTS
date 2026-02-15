import SwiftUI

@main
struct WhatsTheScoreApp: App {
    @StateObject private var viewModel: ActiveMatchViewModel

    init() {
        let repository = MatchStoreRepository()
        _viewModel = StateObject(wrappedValue: ActiveMatchViewModel(repository: repository))
    }

    var body: some Scene {
        WindowGroup {
            ActiveMatchView(viewModel: viewModel)
                .preferredColorScheme(.dark)
        }
    }
}
