// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

@main
struct PesataApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(.brand)
                .onChange(of: phase, initial: true) { _, phase in
                    switch phase {
                    case .active: model.activate()
                    case .background: model.deactivate()
                    default: break
                    }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Group {
            if model.profile == nil {
                OnboardingView()
            } else {
                TabView(selection: $model.tab) {
                    Tab("Oggi", systemImage: "scalemass", value: AppModel.Section.today) { HomeView() }
                    Tab("Andamento", systemImage: "chart.xyaxis.line", value: .trends) { HistoryView() }
                    Tab("Profilo", systemImage: "person", value: .profile) { SettingsView() }
                        .badge(model.backupError == nil ? nil : Text(verbatim: "!"))
                }
            }
        }
        .alert(model.alert?.title ?? "", isPresented: .init(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } }),
               presenting: model.alert) { _ in
            Button("OK") {}
        } message: {
            Text($0.message)
        }
    }
}
