#if DEBUG
import Foundation

/// スクリーンショット用の架空の予定（#83）。Debug ビルドで `-DemoData YES` を付けて起動したときだけ使う。
///
/// 撮りたい画面がそろうように組み合わせている。
/// - 進行中の会議（会議 URL あり。終了まで残り時間を表示）と、その終了と同時に始まる会議（「次: HH:MM …」）
/// - 期限が近いリマインダー（「完了にする」「後で」）
/// - 会議 URL がない予定（「カレンダーで開く」）
///
/// 時刻は生成時の現在時刻から決めて固定し、撮影中に再取得しても表示が変わらないようにする。
/// 会議 URL は実在の会議につながらないよう example.com を使う。
struct DemoProvider: AttentionProvider {
    /// 進行中の会議の終了時刻。次の会議の開始時刻が切りのよい時刻になるよう、5 分単位にそろえる。
    let meetingEnd: Date
    private let japanese: Bool

    init(now: Date = Date(), language: String = Bundle.main.preferredLocalizations.first ?? "en") {
        let step: TimeInterval = 5 * 60
        // 終了まで 25〜30 分になる（45 分の会議の開始から 15〜20 分経過で、開始直後の扱いを過ぎた進行中の会議になる）
        meetingEnd = Date(timeIntervalSinceReferenceDate: (now.timeIntervalSinceReferenceDate / step).rounded(.up) * step)
            .addingTimeInterval(25 * 60)
        japanese = language.hasPrefix("ja")
    }

    func fetchItems(lookahead: TimeInterval) async throws -> [AttentionItem] {
        items
    }

    var items: [AttentionItem] {
        let minute: TimeInterval = 60
        let meetingURL = URL(string: "https://example.com/meeting/demo")
        return [
            AttentionItem(
                title: japanese ? "定例会議" : "Team sync",
                dueAt: meetingEnd.addingTimeInterval(-45 * minute),
                priority: 1,
                source: .calendar,
                actionURL: meetingURL,
                endAt: meetingEnd
            ),
            AttentionItem(
                title: "1on1",
                dueAt: meetingEnd,
                priority: 1,
                source: .calendar,
                actionURL: meetingURL,
                endAt: meetingEnd.addingTimeInterval(30 * minute)
            ),
            AttentionItem(
                title: japanese ? "経費精算を提出" : "Submit expense report",
                dueAt: meetingEnd.addingTimeInterval(60 * minute),
                priority: 1,
                source: .reminder,
                actionURL: nil,
                sourceID: "demo-reminder"
            ),
            AttentionItem(
                title: japanese ? "資料レビュー" : "Design review",
                dueAt: meetingEnd.addingTimeInterval(90 * minute),
                priority: 1,
                source: .calendar,
                actionURL: nil,
                endAt: meetingEnd.addingTimeInterval(120 * minute),
                calendarAppURL: URL(string: "ical://ekevent/demo?method=show&options=more")
            ),
        ]
    }
}
#endif
