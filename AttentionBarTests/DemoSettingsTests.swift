import Foundation
import Testing
@testable import AttentionBar

/// デモ中の設定の変更が、実際の設定（UserDefaults.standard）に書き込まれないことを確かめる（#87）。
@MainActor
struct DemoSettingsTests {
    @Test func demoSettingsDoNotWriteToStandardDefaults() {
        let before = UserDefaults.standard.string(forKey: "menuBarStyle")
        let hiddenBefore = UserDefaults.standard.stringArray(forKey: "hiddenEventKeys")
        let settings = AttentionStore.makeSettings(isDemo: true)
        settings.menuBarStyle = settings.menuBarStyle == .iconOnly ? .full : .iconOnly
        settings.unhideAll()
        #expect(UserDefaults.standard.string(forKey: "menuBarStyle") == before)
        #expect(UserDefaults.standard.stringArray(forKey: "hiddenEventKeys") == hiddenBefore)
    }

    @Test func demoSettingsStartFromDefaultsEachLaunch() {
        let first = AttentionStore.makeSettings(isDemo: true)
        first.lookaheadHours = 48
        let second = AttentionStore.makeSettings(isDemo: true)
        #expect(second.lookaheadHours == 24)
    }
}
