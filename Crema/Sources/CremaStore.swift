import Foundation
import SwiftUI
import UIKit

@MainActor
final class CremaStore: ObservableObject {
    @Published var user: CremaUser?
    @Published var beans: [Bean] = []
    @Published var shots: [Shot] = []
    @Published var stats: CremaStats?
    @Published var isBooting: Bool = true
    @Published var isRefreshing: Bool = false
    @Published var selectedTab: CremaTab = .dashboard
    @Published var pendingPrefill: LogPrefill?
    @Published var toastMessage: ToastBanner?
    @Published var latestRelease: AppLatestResponse?

    private let api = CremaAPIClient.shared
    private var queuedDeepLink: CremaDeepLink?

    struct ToastBanner: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let isError: Bool
    }

    func showToast(_ text: String, isError: Bool = false) {
        toastMessage = ToastBanner(text: text, isError: isError)
        let currentId = toastMessage?.id
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if self.toastMessage?.id == currentId {
                self.toastMessage = nil
            }
        }
    }

    func bootstrap() async {
        isBooting = true
        defer { isBooting = false }

        if api.token == nil {
            user = nil
            await checkForUpdate()
            return
        }

        do {
            try await reloadAll()
            if let queued = queuedDeepLink {
                queuedDeepLink = nil
                applyDeepLink(queued)
            }
        } catch CremaAPIError.unauthorized {
            api.setToken(nil)
            user = nil
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
        await checkForUpdate()
    }

    func reloadAll() async throws {
        isRefreshing = true
        defer { isRefreshing = false }

        async let meReq = api.fetchMe()
        async let beansReq = api.fetchBeans()
        async let shotsReq = api.fetchShots(limit: 300)
        async let statsReq = api.fetchStats()

        let (me, b, s, st) = try await (meReq, beansReq, shotsReq, statsReq)
        self.user = me
        self.beans = b
        self.shots = s
        self.stats = st
    }

    func refreshSilently() async {
        do {
            try await reloadAll()
        } catch CremaAPIError.unauthorized {
            api.setToken(nil)
            user = nil
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func checkForUpdate() async {
        latestRelease = await api.fetchAppLatest()
    }

    var hasNewerRelease: Bool {
        guard let rel = latestRelease?.ios else { return false }
        return rel.build > AppVersion.currentBuild
    }

    func finishAuth(with user: CremaUser) async {
        self.user = user
        do {
            try await reloadAll()
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
        if let queued = queuedDeepLink {
            queuedDeepLink = nil
            applyDeepLink(queued)
        }
    }

    func signOut() async {
        await api.logout()
        user = nil
        beans = []
        shots = []
        stats = nil
        pendingPrefill = nil
        selectedTab = .dashboard
    }

    func handleIncomingURL(_ url: URL) {
        guard let link = CremaDeepLink.parse(url) else { return }
        if case .oauthCode(let code) = link {
            Task {
                do {
                    let res = try await api.exchangeGoogleCode(code)
                    if let u = res.user {
                        await finishAuth(with: u)
                        showToast("Signed in with Google")
                    }
                } catch {
                    showToast(error.localizedDescription, isError: true)
                }
            }
            return
        }
        if user == nil {
            queuedDeepLink = link
            return
        }
        applyDeepLink(link)
    }

    private func applyDeepLink(_ link: CremaDeepLink) {
        switch link {
        case .tab(let tab):
            selectedTab = tab
        case .log(let prefill):
            pendingPrefill = prefill
            selectedTab = .log
        case .oauthCode:
            break
        }
    }

    func openLog(prefill: LogPrefill) {
        pendingPrefill = prefill
        selectedTab = .log
    }

    var activeBeans: [Bean] {
        beans.filter { !$0.archived }
    }

    func bestShot(for beanId: Int) -> Shot? {
        shots
            .filter { !$0.isCafe && $0.beanId == beanId }
            .sorted {
                let r1 = $0.rating ?? 0
                let r2 = $1.rating ?? 0
                if r1 != r2 { return r1 > r2 }
                return $0.brewedAt > $1.brewedAt
            }
            .first
    }

    func hapticSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func hapticTap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
