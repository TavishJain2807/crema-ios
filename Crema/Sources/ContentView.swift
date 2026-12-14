import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: CremaStore

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if store.isBooting {
                    ZStack {
                        CremaTheme.cream.ignoresSafeArea()
                        VStack(spacing: 14) {
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(CremaTheme.copper)
                            Text("Crema")
                                .font(.system(size: 28, weight: .semibold, design: .serif))
                                .foregroundStyle(CremaTheme.ink)
                            ProgressView()
                                .tint(CremaTheme.copper)
                        }
                    }
                } else if store.user == nil {
                    LoginView()
                } else {
                    TabView(selection: $store.selectedTab) {
                        DashboardView()
                            .tabItem { Label("Journal", systemImage: "square.grid.2x2") }
                            .tag(CremaTab.dashboard)

                        HistoryView()
                            .tabItem { Label("History", systemImage: "clock") }
                            .tag(CremaTab.history)

                        LogShotView()
                            .tabItem { Label("Log", systemImage: "plus.circle.fill") }
                            .tag(CremaTab.log)

                        BeansView()
                            .tabItem { Label("Beans", systemImage: "leaf") }
                            .tag(CremaTab.beans)

                        SettingsView()
                            .tabItem { Label("Settings", systemImage: "gearshape") }
                            .tag(CremaTab.settings)
                    }
                    .tint(CremaTheme.copper)
                }
            }

            if let toast = store.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(toast.isError ? Color.red : CremaTheme.okGreen)
                    Text(toast.text)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CremaTheme.ink)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: store.toastMessage)
        .task {
            await store.bootstrap()
        }
    }
}
