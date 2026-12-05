#if DEBUG
import Foundation
import Testing
@testable import AttentionBar

/// スクリーンショット用の架空の予定が、撮りたい画面になる組み合わせかを確かめる（#83）。
struct DemoProviderTests {
    /// 5 分の境界ちょうど・直後・直前のどれでも、同じ画面になることを確かめる。
    private static let startTimes: [Date] = [base, base.addingTimeInterval(1), base.addingTimeInterval(299)]

    @Test(arguments: startTimes)
    func showsOngoingMeetingWithURLFirst(start: Date) throws {
        let demo = DemoProvider(now: start, language: "ja")
        let top = try #require(PriorityEngine.select(from: demo.items, now: start))
        #expect(top.title == "定例会議")
        #expect(top.actionURL != nil)
        #expect(PriorityEngine.tier(of: top, now: start) == .ongoingEvent)
        #expect(AttentionStore.menuBarTitle(item: top, deniedSources: [], now: start, localization: japanese).contains("残り"))
    }

    @Test(arguments: startTimes)
    func remainingTimeIsAboutHalfAnHour(start: Date) {
        let remaining = DemoProvider(now: start, language: "ja").meetingEnd.timeIntervalSince(start)
        #expect(remaining >= 25 * 60 && remaining < 30 * 60)
    }

    @Test func announcesBackToBackMeeting() throws {
        let demo = DemoProvider(now: base, language: "ja")
        let top = try #require(PriorityEngine.select(from: demo.items, now: base))
        let following = try #require(PriorityEngine.followingEvent(after: top, in: demo.items))
        #expect(following.title == "1on1")
        #expect(following.dueAt == demo.meetingEnd)
    }

    @Test func includesCompletableReminderAndEventWithoutMeetingURL() {
        let items = DemoProvider(now: base, language: "ja").items
        #expect(items.contains { $0.source == .reminder && $0.sourceID != nil })
        #expect(items.contains { $0.source == .calendar && $0.actionURL == nil && $0.calendarAppURL != nil })
    }

    @Test @MainActor func allItemsAppearInThePopup() {
        let items = DemoProvider(now: base, language: "ja").items
        #expect(PriorityEngine.ranked(from: items, now: base).count == items.count)
        // 先読み時間をいちばん短く（6 時間）していても、実際の予定と同じ範囲に収まる
        let shortestLookahead = TimeInterval(AppSettings.lookaheadChoices.min()! * 60 * 60)
        #expect(items.allSatisfy { $0.dueAt.timeIntervalSince(base) < shortestLookahead })
    }

    @Test func meetingURLsDoNotPointToRealMeetings() {
        let urls = DemoProvider(now: base, language: "ja").items.compactMap(\.actionURL)
        #expect(!urls.isEmpty)
        #expect(urls.allSatisfy { $0.host == "example.com" })
    }

    @Test func usesEnglishTitlesForOtherLanguages() {
        let titles = DemoProvider(now: base, language: "en").items.map(\.title)
        #expect(titles.contains("Team sync"))
        #expect(!titles.contains("定例会議"))
    }

    /// 開始時刻の知らせのスクリーンショット用：次の会議（URL あり）を、今始まる予定として出す。
    @Test func startAlertShowsNextMeetingAsStartingNow() throws {
        let demo = DemoProvider(now: base, language: "ja")
        let item = try #require(AttentionStore.demoStartAlertItem(from: demo.items, now: base))
        #expect(item.title == "1on1")
        #expect(item.dueAt == base)
        #expect(item.actionURL?.host == "example.com")
        #expect(item.endAt == base.addingTimeInterval(30 * 60))
    }

    @Test func startAlertStyleIsOffUnlessRequested() {
        // 引数なしの起動（テストの実行も同じ）では知らせを出さない
        #expect(AttentionStore.demoStartAlertStyle == nil)
    }
}
#endif
