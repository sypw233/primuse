import SwiftUI

// MARK: - 搓擦条 / 音量条

/// iOS 5 的滑块：一条内凹的深槽 + 蓝色已填充段 + 一枚白色金属圆钮。
/// 搓擦条与音量条是同一个东西，只是刻度不同，所以只做一个。
public struct SkeuoSlider: View {
    @Binding public var value: Double          // 0...1
    public var isEnabled: Bool
    public var trackHeight: CGFloat
    public var knobDiameter: CGFloat
    public var onEditingChanged: (Bool) -> Void

    @State private var isDragging = false

    public init(
        value: Binding<Double>,
        isEnabled: Bool = true,
        trackHeight: CGFloat = 9,
        knobDiameter: CGFloat = 26,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self._value = value
        self.isEnabled = isEnabled
        self.trackHeight = trackHeight
        self.knobDiameter = knobDiameter
        self.onEditingChanged = onEditingChanged
    }

    public var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let clamped = min(max(value, 0), 1)
            let knobX = min(max(clamped * width, knobDiameter / 2), width - knobDiameter / 2)

            ZStack(alignment: .leading) {
                // 槽
                Capsule()
                    .fill(SkeuoSurface.groove)
                    .frame(height: trackHeight)
                    .skeuoInset(cornerRadius: trackHeight / 2)

                // 已填充
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.55, green: 0.78, blue: 1.0),
                                SkeuoColor.accent,
                                SkeuoColor.accentDark
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: max(knobX, trackHeight), height: trackHeight)
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(Color.white.opacity(0.35))
                            .frame(height: max(trackHeight / 3, 1))
                            .padding(.horizontal, 2)
                    }

                // 圆钮
                Circle()
                    .fill(SkeuoSurface.knob)
                    .overlay {
                        Circle()
                            .strokeBorder(Color.black.opacity(0.30), lineWidth: 1)
                    }
                    .overlay {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(0.0), .black.opacity(0.12)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .padding(1)
                    }
                    .frame(width: knobDiameter, height: knobDiameter)
                    .shadow(color: .black.opacity(0.45), radius: 1.5, y: 1)
                    .offset(x: knobX - knobDiameter / 2)
                    .scaleEffect(isDragging ? 1.08 : 1)
                    .animation(.easeOut(duration: 0.1), value: isDragging)
            }
            .frame(maxHeight: .infinity, alignment: .center)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        guard isEnabled else { return }
                        if !isDragging {
                            isDragging = true
                            onEditingChanged(true)
                        }
                        value = min(max(gesture.location.x / width, 0), 1)
                    }
                    .onEnded { _ in
                        guard isEnabled else { return }
                        isDragging = false
                        onEditingChanged(false)
                    }
            )
        }
        .frame(height: knobDiameter)
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100))%")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + 0.05, 1)
            case .decrement: value = max(value - 0.05, 0)
            @unknown default: break
            }
        }
    }
}

/// 播放页那一整块：左侧已播时间、中间搓擦条、右侧剩余时间。
public struct SkeuoProgressBar: View {
    @Binding public var progress: Double
    public var elapsed: String
    public var remaining: String
    public var isLive: Bool
    public var onEditingChanged: (Bool) -> Void

    public init(
        progress: Binding<Double>,
        elapsed: String,
        remaining: String,
        isLive: Bool = false,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self._progress = progress
        self.elapsed = elapsed
        self.remaining = remaining
        self.isLive = isLive
        self.onEditingChanged = onEditingChanged
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(elapsed)
                .font(SkeuoFont.timecode())
                .foregroundStyle(SkeuoColor.textOnDark)
                .monospacedDigit()
                .frame(minWidth: 34, alignment: .leading)

            SkeuoSlider(value: $progress, isEnabled: !isLive, onEditingChanged: onEditingChanged)
                .frame(height: SkeuoMetrics.sliderKnobSize)

            if !isLive {
                Text(remaining)
                    .font(SkeuoFont.timecode())
                    .foregroundStyle(SkeuoColor.textOnDark)
                    .monospacedDigit()
                    .frame(minWidth: 38, alignment: .trailing)
            }
        }
        .padding(.horizontal, 10)
    }
}

/// 音量条：两端小喇叭 + 一条滑块。
public struct SkeuoVolumeBar: View {
    @Binding public var volume: Double

    public init(volume: Binding<Double>) {
        self._volume = volume
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            SkeuoSlider(value: $volume, trackHeight: 9, knobDiameter: 26)
                .frame(height: SkeuoMetrics.sliderKnobSize)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
        }
        .padding(.horizontal, 10)
        .frame(height: SkeuoMetrics.volumeAreaHeight)
    }
}

// MARK: - 控制带

/// 46pt 高的一排传输键：上一首 / 播放暂停 / 下一首 / AirPlay。
public struct SkeuoTransportBand: View {
    public var isPlaying: Bool
    public var onPrevious: () -> Void
    public var onPlayPause: () -> Void
    public var onNext: () -> Void
    public var onAirPlay: () -> Void

    public init(
        isPlaying: Bool,
        onPrevious: @escaping () -> Void = {},
        onPlayPause: @escaping () -> Void = {},
        onNext: @escaping () -> Void = {},
        onAirPlay: @escaping () -> Void = {}
    ) {
        self.isPlaying = isPlaying
        self.onPrevious = onPrevious
        self.onPlayPause = onPlayPause
        self.onNext = onNext
        self.onAirPlay = onAirPlay
    }

    public var body: some View {
        HStack(spacing: 0) {
            transport("backward.end.fill", size: 24, action: onPrevious)
            transport(isPlaying ? "pause.fill" : "play.fill", size: 28, action: onPlayPause)
            transport("forward.end.fill", size: 24, action: onNext)
            transport("airplayaudio", size: 24, action: onAirPlay)
        }
        .frame(height: SkeuoMetrics.controlBandHeight)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(white: 0.30), Color(white: 0.14), Color(white: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(height: SkeuoMetrics.hairline)
        }
    }

    private func transport(_ symbol: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .regular))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, Color(white: 0.78)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(maxWidth: .infinity)
                .frame(height: SkeuoMetrics.controlBandHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
