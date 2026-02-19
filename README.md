# MenuBar15Timer (macOS)

15分（900秒）カウントダウンのメニューバー常駐タイマーです。

## 構成

- `MenuBar15Timer/MenuBar15Timer.xcodeproj`
- `MenuBar15Timer/MenuBar15Timer/AppDelegate.swift`
- `MenuBar15Timer/MenuBar15Timer/MenuBar15TimerApp.swift`
- `MenuBar15Timer/MenuBar15Timer/TimerEngine.swift`
- `MenuBar15Timer/MenuBar15Timer/TimerMenuView.swift`
- `MenuBar15Timer/MenuBar15Timer/MenuBarLabelView.swift`
- `MenuBar15Timer/MenuBar15Timer/LaunchAtLoginManager.swift`
- `MenuBar15Timer/MenuBar15Timer/NotificationManager.swift`
- `MenuBar15Timer/MenuBar15Timer/SettingsView.swift`
- `MenuBar15Timer/MenuBar15Timer/Info.plist`
- `MenuBar15Timer/MenuBar15Timer/MenuBar15Timer.entitlements`

## 実装ポイント

- メニューバー常駐: `MenuBarExtra`
- Dock非表示: `LSUIElement = true`（`Info.plist`）
- 15分カウントダウン: `TimerEngine.defaultDuration = 900`
- 操作: `Start / Pause(Resume) / Reset / Quit`
- メニューバー表示: `mm:ss`
- 通知: `UNUserNotificationCenter` + `NSSound.beep()`
- 正確な時刻計算: `startedAt` + `pausedAt` + `accumulatedPause`
- ログイン起動: `SMAppService.mainApp.register()/unregister()`

## 必要な設定

1. Xcodeで `MenuBar15Timer/MenuBar15Timer.xcodeproj` を開く
2. `Signing & Capabilities` で Team を選択
3. Bundle Identifier を固有値に変更（例: `com.yourname.MenuBar15Timer`）

補足:
- `Launch at Login` は macOS 13+ を前提
- `SMAppService.mainApp` はサイン済みアプリで動作が安定
- 通知許可は初回起動時に要求

## ビルド・実行確認手順

1. Xcode で Run
2. メニューバーに `mm:ss` が表示されることを確認
3. `Start` でカウントダウン開始、`Pause`/`Resume`/`Reset` が動くことを確認
4. 00:00 到達時に通知とサウンドが出ることを確認
5. メニューの `Launch at Login` をON
6. `System Settings > General > Login Items` に登録されていることを確認
7. 一度アプリを終了してログインし直し、自動起動を確認

## entitlements / Info.plist

- Entitlements: `com.apple.security.app-sandbox = false`
- `Info.plist`:
  - `LSUIElement = true`
  - `NSSupportsAutomaticTermination = false`
