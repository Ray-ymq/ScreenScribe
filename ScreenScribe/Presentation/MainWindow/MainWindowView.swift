import SwiftUI

struct MainWindowView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        NavigationSplitView {
            List {
                Section("当前会话") {
                    Label(model.selectedSource?.title ?? "未选择来源", systemImage: "rectangle.on.rectangle")
                    Label(model.defaultModel.displayName, systemImage: "cpu")
                    Label(model.displayedTranscriptionLanguage, systemImage: "character.bubble")
                    Label(model.state.rawValue, systemImage: "circle.fill")
                }

                Section("状态") {
                    LabeledContent("音频", value: model.audioLevel.isSilent ? "静音" : "有声音")
                    LabeledContent("实时状态", value: realtimeModeLabel)
                    LabeledContent(
                        "结果延迟",
                        value: String(format: "%.1f 秒", model.realtimeMetrics.submissionToDisplayDuration)
                    )
                    LabeledContent(
                        "排队耗时",
                        value: String(format: "%.1f 秒", model.realtimeMetrics.queueDuration)
                    )
                    LabeledContent("跳过窗口", value: "\(model.realtimeMetrics.skippedWindowCount)")
                }
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 250)
        } detail: {
            VStack(spacing: 0) {
                header
                if let realtimeNotice = model.realtimeNotice {
                    realtimeBanner(realtimeNotice)
                }
                Divider()
                transcript
            }
        }
        .alert("幕语", isPresented: errorPresented) {
            if model.requiresModelDownload {
                Button("打开设置") {
                    model.errorMessage = nil
                    openSettings()
                }
            }
            Button("好", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "未知错误")
        }
    }

    private func realtimeBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: model.realtimeMode == .suspended ? "pause.circle" : "tortoise")
            Text(message)
                .font(.callout)
            Spacer()
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.vertical, 9)
        .background(.quaternary.opacity(0.45))
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("实时文稿")
                        .font(.title2.bold())
                    Text(model.state == .finalizing ? "正在进行完整音频二次精转" : "实时文稿会在停止后由精转结果重新整理")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if model.state == .finalizing {
                    ProgressView(value: model.finalizationProgress)
                        .frame(width: 160)
                }
            }

            HStack(spacing: 10) {
                sourceMenu
                Spacer()
                recordingControls
            }
        }
        .padding()
    }

    private var sourceMenu: some View {
        Menu {
            Button("整屏") { model.chooseSource(kind: .display) }
            Button("单窗口") { model.chooseSource(kind: .window) }
            Button("单应用") { model.chooseSource(kind: .application) }
        } label: {
            Label(model.selectedSource?.title ?? "选择捕获来源", systemImage: "rectangle.on.rectangle")
        }
        .disabled(model.state == .recording || model.state == .paused)
    }

    @ViewBuilder
    private var recordingControls: some View {
        switch model.state {
        case .idle, .completed, .failed:
            if model.isDefaultModelInstalled {
                Button {
                    model.start()
                } label: {
                    Label("开始录音", systemImage: "record.circle")
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button {
                    openSettings()
                } label: {
                    Label("下载模型后录音", systemImage: "arrow.down.circle")
                }
                .buttonStyle(.borderedProminent)
            }
        case .preparing:
            ProgressView("准备录音…")
        case .recording:
            Button {
                model.pause()
            } label: {
                Label("暂停", systemImage: "pause.circle")
            }
            Button(role: .destructive) {
                model.stop()
            } label: {
                Label("停止录音", systemImage: "stop.circle")
            }
        case .paused:
            Button {
                model.resume()
            } label: {
                Label("继续录音", systemImage: "play.circle")
            }
            Button(role: .destructive) {
                model.stop()
            } label: {
                Label("停止录音", systemImage: "stop.circle")
            }
        case .finalizing:
            ProgressView("整理文稿…")
        }
    }

    @ViewBuilder
    private var transcript: some View {
        if model.paragraphs.isEmpty {
            ContentUnavailableView(
                "尚无文稿",
                systemImage: "text.bubble",
                description: Text("从菜单栏选择来源并开始录制后，临时文稿会显示在这里。")
            )
        } else {
            List(model.paragraphs) { paragraph in
                VStack(alignment: .leading, spacing: 6) {
                    Text(timestamp(paragraph.startTime))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Text(paragraph.text)
                        .textSelection(.enabled)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }

    private func timestamp(_ value: TimeInterval) -> String {
        let seconds = max(0, Int(value))
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
    }

    private var realtimeModeLabel: String {
        switch model.realtimeMode {
        case .live: "实时"
        case .throttled: "降频"
        case .suspended: "已暂停"
        }
    }
}
