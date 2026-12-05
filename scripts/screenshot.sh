#!/bin/bash
# 架空の予定（デモデータ）で AttentionBar を起動し、メニューバーの項目とポップアップを撮影する（#83）。
#
# 使い方:
#   scripts/screenshot.sh [出力先ディレクトリ]      # 既定: build/screenshots
#   SCREENSHOT_LANG=en scripts/screenshot.sh       # 英語の画面（既定: ja）
#   SCREENSHOT_BACKDROP=#202830 scripts/screenshot.sh   # 背景の色（既定: #6F87A6。none で背景を置かない）
#   SCREENSHOT_SCENE=start-alert scripts/screenshot.sh  # 開始時刻の全画面の知らせを撮る（既定: popup）
#   SCREENSHOT_SCENE=start-alert-panel scripts/screenshot.sh  # 開始時刻のパネルの知らせを撮る
#
# 撮影の間だけ、メインのディスプレイ全体を単色のウインドウで覆う。メニューバーとポップアップは半透明で、
# 壁紙やほかのウインドウが透けるため。壁紙などの設定は変えない。
#
# 前提:
#   - このスクリプトを実行するアプリ（ターミナルなど）に「画面収録」の許可がある
#     （システム設定 → プライバシーとセキュリティ → 画面収録とシステムオーディオ録音）
#   - 配布版・Debug ビルドの AttentionBar を終了しておく（メニューバーに 2 つ並ぶため）
#
# 流れ: Debug ビルド → `-DemoData YES` で起動 → メニューバーの項目をクリックしてもらう
#       → ポップアップが開いたのを検知して撮影 → デモを終了する
#
# 出力:
#   popup.png    ポップアップのウインドウ（影つき）
#   screen.png   ポップアップの左右の範囲を画面の上端まで伸ばした範囲（メニューバーの項目を含む。周りの余白つき）
#   start-alert.png        （SCREENSHOT_SCENE=start-alert）全画面の知らせを出したメインのディスプレイ全体
#   start-alert-panel.png  （SCREENSHOT_SCENE=start-alert-panel）パネルの知らせのウインドウ（影つき）
#   知らせの 2 つはクリック不要。次の会議（1on1）を、今始まる予定として出す（`-DemoStartAlert`）。
#
# メニューバーの項目だけは撮らない。macOS 27 では項目がアプリのウインドウとして見えず、
# 位置を知るにはアクセシビリティの許可が要るため。ポップアップは項目の真下に開くので、screen.png に項目が写る。
# メインのディスプレイのメニューバーで撮る前提（ほかのディスプレイでは screen.png の範囲がずれる）。
set -euo pipefail

cd "$(dirname "$0")/.."

OUT="${1:-build/screenshots}"
LANG_CODE="${SCREENSHOT_LANG:-ja}"
SCENE="${SCREENSHOT_SCENE:-popup}"
case "$SCENE" in
    popup) ALERT_ARGS=() ;;
    start-alert) ALERT_ARGS=(-DemoStartAlert fullScreen) ;;
    start-alert-panel) ALERT_ARGS=(-DemoStartAlert panel) ;;
    *) echo "SCREENSHOT_SCENE は popup・start-alert・start-alert-panel のどれかです" >&2; exit 1 ;;
esac
BACKDROP="${SCREENSHOT_BACKDROP:-#6F87A6}"
DERIVED=build
APP="$DERIVED/Build/Products/Debug/AttentionBar.app"
WAIT_SECONDS=120
MARGIN=24

if pgrep -f "AttentionBar.app/Contents/MacOS/AttentionBar" >/dev/null; then
    echo "AttentionBar が起動中です。メニューバーのポップアップの「終了」で終了してから実行してください。" >&2
    exit 1
fi

echo "==> Debug ビルド"
# 撮影用のビルドはこの Mac で動かすだけなので、開発用の証明書がなくても作れるよう、ad hoc 署名にする
xcodebuild build -project AttentionBar.xcodeproj -scheme AttentionBar -derivedDataPath "$DERIVED" -quiet \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=

# 指定したプロセスのウインドウを「番号 X Y 幅 高さ」で列挙する小さな道具。
# ウインドウの番号と位置だけを読むので、画面収録の許可がなくても動く。
TOOL_DIR="$(mktemp -d)"
cat > "$TOOL_DIR/windows.swift" <<'SWIFT'
import CoreGraphics
import Foundation

let pid = Int32(CommandLine.arguments[1])!
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
for window in windows where (window[kCGWindowOwnerPID as String] as? Int32) == pid {
    guard let number = window[kCGWindowNumber as String] as? Int,
          let bounds = window[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
    print(number, Int(bounds["X"]!), Int(bounds["Y"]!), Int(bounds["Width"]!), Int(bounds["Height"]!))
}
SWIFT
xcrun swiftc -O -o "$TOOL_DIR/windows" "$TOOL_DIR/windows.swift"

# 背景にする単色のウインドウ。マウスの操作は素通りさせ、ポップアップ（より上のレベル）の下に置く。
cat > "$TOOL_DIR/backdrop.swift" <<'SWIFT'
import AppKit

let hex = CommandLine.arguments[1].trimmingCharacters(in: CharacterSet(charactersIn: "#"))
guard hex.count == 6, let value = UInt32(hex, radix: 16) else {
    FileHandle.standardError.write("背景の色は #RRGGBB で指定してください\n".data(using: .utf8)!)
    exit(1)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// screens.first はメニューバーのあるメインのディスプレイ
let screen = NSScreen.screens.first!
let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
window.backgroundColor = NSColor(
    srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
    green: CGFloat((value >> 8) & 0xFF) / 255,
    blue: CGFloat(value & 0xFF) / 255,
    alpha: 1
)
window.level = .floating
window.ignoresMouseEvents = true
window.collectionBehavior = [.canJoinAllSpaces, .stationary]
window.orderFrontRegardless()
app.run()
SWIFT
BACKDROP_PID=""
if [ "$BACKDROP" != "none" ]; then
    xcrun swiftc -O -o "$TOOL_DIR/backdrop" "$TOOL_DIR/backdrop.swift"
    "$TOOL_DIR/backdrop" "$BACKDROP" &
    BACKDROP_PID=$!
    disown "$BACKDROP_PID"  # 終了させたときの「Terminated」の表示を出さない
    # 背景を置いてから起動・撮影する。失敗しても撮影は続けられるよう、ここでは止めない
    trap 'kill "$BACKDROP_PID" 2>/dev/null || true; rm -r "$TOOL_DIR"' EXIT
fi

echo "==> デモデータで起動（言語: ${LANG_CODE}）"
open -n "$APP" --args -DemoData YES -AppleLanguages "($LANG_CODE)" ${ALERT_ARGS[@]+"${ALERT_ARGS[@]}"}
PID=""
for _ in $(seq 1 20); do
    PID="$(pgrep -n -f "$APP/Contents/MacOS/AttentionBar" || true)"
    [ -n "$PID" ] && break
    sleep 0.5
done
if [ -z "$PID" ]; then
    echo "起動を確認できませんでした" >&2
    exit 1
fi
trap 'kill "$PID" 2>/dev/null || true; [ -n "$BACKDROP_PID" ] && kill "$BACKDROP_PID" 2>/dev/null; rm -r "$TOOL_DIR"' EXIT

# ポップアップは、デモのプロセスが持つウインドウのうち、いちばん大きいもの
popup_window() { "$TOOL_DIR/windows" "$PID" | awk '$5 > 100 { print $4 * $5, $0 }' | sort -rn | head -1 | cut -d' ' -f2-; }

if [ "$SCENE" != "popup" ]; then
    # 知らせは起動後の最初の取得で出る。クリックは要らない
    echo "==> 開始時刻の知らせを待っています"
    ALERT=""
    for _ in $(seq 1 40); do
        ALERT="$(popup_window)"
        [ -n "$ALERT" ] && break
        sleep 0.5
    done
    if [ -z "$ALERT" ]; then
        echo "知らせのウインドウが見つかりませんでした（デモの PID: ${PID}）" >&2
        "$TOOL_DIR/windows" "$PID" >&2 || true
        exit 1
    fi
    # 表示のアニメーションと描画が終わるのを待つ
    sleep 1
    ALERT="$(popup_window)"
    mkdir -p "$OUT"
    read -r A_ID _ <<<"$ALERT"
    if [ "$SCENE" = "start-alert" ]; then
        # 全画面の知らせはメニューバーと Dock も覆うので、メインのディスプレイ全体を撮る
        screencapture -x -m "$OUT/start-alert.png"
    else
        screencapture -x -l "$A_ID" "$OUT/start-alert-panel.png"
    fi
    echo ""
    echo "==> 保存しました: ${OUT}"
    ls -1 "$OUT"
    echo ""
    echo "撮影した画像に、デモ以外のウインドウや通知が写っていないか確認してください。"
    exit 0
fi

echo ""
echo "メニューバーの AttentionBar（📅）をクリックして、ポップアップを開いてください（${WAIT_SECONDS} 秒以内）。"
echo "開いたら自動で撮影します。ポップアップの外はクリックしないでください。"
# 実行の仕方によっては、上の案内が終わるまで表示されないため、音でも知らせる
afplay /System/Library/Sounds/Glass.aiff 2>/dev/null &
POPUP=""
for _ in $(seq 1 $((WAIT_SECONDS * 2))); do
    POPUP="$(popup_window)"
    [ -n "$POPUP" ] && break
    sleep 0.5
done
if [ -z "$POPUP" ]; then
    echo "ポップアップが開かれませんでした（デモの PID: ${PID}）" >&2
    echo "PID ${PID} のウインドウ（番号 X Y 幅 高さ）:" >&2
    "$TOOL_DIR/windows" "$PID" >&2 || true
    echo "起動中の AttentionBar:" >&2
    pgrep -lf "AttentionBar.app/Contents/MacOS/AttentionBar" >&2 || true
    exit 1
fi
# 開くアニメーションと、ボタンの描画が終わるのを待つ
sleep 1
POPUP="$(popup_window)"

mkdir -p "$OUT"
read -r P_ID P_X P_Y P_W P_H <<<"$POPUP"
screencapture -x -l "$P_ID" "$OUT/popup.png"
X=$(( P_X - MARGIN )); [ "$X" -lt 0 ] && X=0
screencapture -x -R "$X,0,$(( P_W + MARGIN * 2 )),$(( P_Y + P_H + MARGIN ))" "$OUT/screen.png"

echo ""
echo "==> 保存しました: ${OUT}"
ls -1 "$OUT"
echo ""
echo "撮影した画像に、デモ以外のウインドウやメニューバーの項目が写っていないか確認してください。"
