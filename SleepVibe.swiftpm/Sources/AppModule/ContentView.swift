import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = VibrationController()

    @State private var selectedMode: SleepMode = .utouto
    @State private var durationHours = 2
    @State private var durationMinutes = 0
    @State private var useStartDelay = true
    @State private var isDimmed = false

    private var durationSeconds: Int {
        durationHours * 3_600 + durationMinutes * 60
    }

    var body: some View {
        ZStack {
            NavigationStack {
                Form {
                    Section("モード") {
                        Picker("モード", selection: $selectedMode) {
                            ForEach(SleepMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(controller.isRunning)

                        Text(selectedMode.detail)
                            .foregroundStyle(.secondary)
                    }

                    Section("動作時間") {
                        HStack(spacing: 24) {
                            Picker("時間", selection: $durationHours) {
                                ForEach(0...12, id: \.self) { hour in
                                    Text("\(hour)時間").tag(hour)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(maxWidth: .infinity)

                            Picker("分", selection: $durationMinutes) {
                                ForEach(Array(stride(from: 0, through: 55, by: 5)), id: \.self) { minute in
                                    Text("\(minute)分").tag(minute)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(maxWidth: .infinity)
                        }
                        .frame(height: 150)
                        .disabled(controller.isRunning)

                        Toggle("開始まで10秒待つ（GO++を置く時間）", isOn: $useStartDelay)
                            .disabled(controller.isRunning)

                        if durationSeconds == 0 {
                            Text("1分以上に設定してください。")
                                .foregroundStyle(.red)
                        }
                    }

                    if controller.isRunning {
                        Section("実行中") {
                            LabeledContent("モード", value: controller.activeMode?.title ?? "-")
                            if controller.delayRemainingSeconds > 0 {
                                LabeledContent("開始まで", value: "\(controller.delayRemainingSeconds)秒")
                            }
                            LabeledContent("残り時間", value: formattedDuration(controller.remainingSeconds))
                            LabeledContent("次の振動まで", value: "\(controller.nextVibrationInSeconds)秒")
                            LabeledContent("振動した回数", value: "\(controller.vibrationCount)回")

                            Button("画面を暗くする") {
                                isDimmed = true
                            }
                        }
                    }

                    Section {
                        Button {
                            controller.testVibration()
                        } label: {
                            Label("振動をテスト", systemImage: "iphone.radiowaves.left.and.right")
                        }
                        .disabled(controller.isRunning)

                        if controller.isRunning {
                            Button(role: .destructive) {
                                controller.stop()
                                isDimmed = false
                            } label: {
                                Label("停止", systemImage: "stop.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                        } else {
                            Button {
                                controller.start(
                                    mode: selectedMode,
                                    durationSeconds: durationSeconds,
                                    delaySeconds: useStartDelay ? 10 : 0
                                )
                            } label: {
                                Label("開始", systemImage: "play.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .disabled(durationSeconds == 0)
                        }
                    }

                    Section("注意") {
                        Text("GO++をiPhoneの上に置いて使う想定です。振動でずれたり落ちたりしないよう固定し、GO++のメインボタンが押されない向きに置いてください。")
                        Text("このアプリを表示したまま使ってください。画面をロックしたり、他のアプリへ切り替えたりすると、iOSの仕様でタイマーと振動が止まる可能性があります。")
                        Text("実行中は画面が自動で消えないようにします。明るさを下げ、充電しながら使うことをおすすめします。")
                        Text("振動がGO++にどう伝わるかで結果が変わるため、狙った睡眠タイプになることは保証できません。")

                        if !controller.supportsCoreHaptics {
                            Text("この端末はCore Hapticsに対応していないため、標準の振動を使います。振動の長さは約1秒に調整できません。")
                                .foregroundStyle(.orange)
                        }

                        if let statusMessage = controller.statusMessage {
                            Text(statusMessage)
                                .foregroundStyle(.orange)
                        }
                    }
                }
                .navigationTitle("SleepVibe")
            }

            if isDimmed && controller.isRunning {
                ZStack {
                    Color.black.ignoresSafeArea()

                    VStack(spacing: 12) {
                        Text(controller.activeMode?.title ?? "")
                            .font(.headline)
                        Text("残り \(formattedDuration(controller.remainingSeconds))")
                            .font(.title3.monospacedDigit())
                        if controller.delayRemainingSeconds > 0 {
                            Text("開始まで \(controller.delayRemainingSeconds)秒")
                                .font(.headline.monospacedDigit())
                        }
                        Text("画面を2秒長押しすると戻ります")
                            .font(.footnote)
                    }
                    .foregroundStyle(.gray)
                }
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 2) {
                    isDimmed = false
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                controller.noteScenePhase(.active)
            case .inactive:
                controller.noteScenePhase(.inactive)
            case .background:
                controller.noteScenePhase(.background)
            @unknown default:
                break
            }
        }
        .onChange(of: controller.isRunning) { _, isRunning in
            if !isRunning {
                isDimmed = false
            }
        }
    }

    private func formattedDuration(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3_600
        let minutes = (totalSeconds % 3_600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    ContentView()
}
