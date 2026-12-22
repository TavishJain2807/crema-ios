import SwiftUI

@main
struct CremaApp: App {
    @StateObject private var store = CremaStore()
    @AppStorage("crema.appearance") private var appearanceMode = "system"

    private var preferredScheme: ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--uitest-detail") {
                UITestDetailHost()
                    .preferredColorScheme(preferredScheme)
            } else {
                ContentView()
                    .environmentObject(store)
                    .preferredColorScheme(preferredScheme)
                    .onOpenURL { url in
                        store.handleIncomingURL(url)
                    }
            }
            #else
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(preferredScheme)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
            #endif
        }
    }
}

#if DEBUG
private struct UITestDetailHost: View {
    @StateObject private var store = CremaStore()
    let sampleShot: Shot = {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 1600))
        let tallImg = renderer.image { ctx in
            UIColor.brown.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
        }
        CremaImageCache.shared.setObject(tallImg, forKey: NSString(string: "/api/shots/65/photo?v=1"))
        return Shot(
            id: 65, beanId: nil, beanName: "Amaltas Blend", beanRoaster: "Blue Tokai",
            method: "latte", doseG: 10, yieldG: 21, timeS: 32, grind: "",
            tempC: 96, pressureBar: 9.5, preinfusionS: 5, tds: nil, ey: nil,
            milkType: "Whole milk", milkVolumeMl: 150, rating: 3,
            acidity: 1, body: 3, sweetness: 2, bitterness: 2, aftertaste: 3,
            flavorTags: [], tastingNotes: "", notes: "",
            machine: "Wonderchef", grinder: "Agaro", basket: "Pressurized Basket",
            favorite: false, isCafe: false, cafeName: "", drinkName: "",
            brewedAt: "2026-12-15T12:30:53Z", createdAt: "2026-12-15T12:32:24Z",
            updatedAt: "2026-12-15T12:32:55Z",
            photo: ShotPhoto(
                url: "/api/shots/65/photo?v=1",
                thumbUrl: "/api/shots/65/photo?v=1",
                width: 900,
                height: 1600,
                addedAt: "2026-12-15T12:32:27Z"
            )
        )
    }()
    var body: some View {
        NavigationStack {
            ShotDetailView(shot: sampleShot)
        }
        .environmentObject(store)
    }
}
#endif
