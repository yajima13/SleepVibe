# SleepVibe

Pokémon GO Plus + を iPhone の上に置き、iPhone を定期的に振動させて
ポケモンスリープの睡眠タイプ調整を試すための個人用 iOS アプリです。

- うとうと: 15 秒ごとに約 1 秒、強く振動
- すやすや: 2 分ごとに約 1 秒、強く振動
- 動作時間: 5 分刻み、最大 12 時間
- 開始まで 10 秒待つ設定あり
- 実行中は画面が自動で消えない。黒画面表示あり（2 秒長押しで戻る）

アプリを表示したまま使う前提です。画面ロックや他アプリへの切り替えで
タイマーと振動が止まる可能性があります。狙った睡眠タイプになることは
保証できません。

## 構成

- `SleepVibe/` + `SleepVibe.xcodeproj/` — Xcode プロジェクト（iOS 17 以降）
- `SleepVibe.swiftpm/` — iPad の Swift Playgrounds 用
- `.github/workflows/build-unsigned-ipa.yml` — GitHub Actions の macOS
  ランナーで署名なし IPA をビルドするワークフロー

## iPhone へ入れる方法

### A. 無料: GitHub Actions + AltStore Classic（PC 中心）

1. このフォルダを GitHub リポジトリに置く（公開リポジトリだと
   macOS ランナーが無料。非公開は無料枠の消費が速い）。
2. Actions タブで「Build unsigned IPA」を実行し、成果物
   `SleepVibe-unsigned.ipa` を PC にダウンロードする。
3. PC に AltServer（Windows / Mac）を入れ、iPhone に AltStore Classic を
   インストールする。Windows では Apple 公式サイト版の iTunes / iCloud が必要。
4. AltStore から IPA を開いて、自分の Apple ID で署名して入れる。

無料 Apple ID の署名は 7 日で切れるため、AltServer が動く PC と同じ
Wi-Fi に iPhone があるときに自動更新させるか、手動で更新する。
同時に有効化できるのは AltStore 本体を含め 3 アプリまで。

### B. 有料: Swift Playgrounds + TestFlight（iPad 中心）

Apple Developer Program（年 12,800 円、2026 年 12 月時点の日本価格）に
加入し、iPad の Swift Playgrounds から `SleepVibe.swiftpm` を
App Store Connect へアップロードして、TestFlight の内部テストで
iPhone へ入れる。TestFlight ビルドは 90 日で期限切れになる。

Bundle Identifier は仮の `com.example.SleepVibe`。TestFlight に出す前に
自分のものへ変更すること。
