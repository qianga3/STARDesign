import STARUI
import SwiftUI

struct ProgressBarDemo: View {
    @State private var progress: CGFloat = 0.45
    @State private var circular = false

    var body: some View {
        Form {
            Section {
                Text(Double(progress).formatted(.percent.precision(.fractionLength(0))))
                    .font(.title2.monospacedDigit())

                ProgressBar(
                    progress: progress,
                    colors: [.indigo, .blue],
                    backgroundColor: .secondary.opacity(0.2),
                    style: circular ? .circular : .linear,
                    lineWidth: 8,
                    animated: false
                )
                .frame(height: circular ? 106 : 16)
                .frame(maxWidth: .infinity)

                Slider(value: $progress, in: 0...1) {
                    Text("进度")
                }
                Toggle("环形进度条", isOn: $circular)
            }
        }
    }
}

struct PageIndicatorDemo: View {
    @State private var selectedPage = 0
    private let pageCount = 4

    var body: some View {
        Form {
            Section {
                PageIndicatorView(
                    totalPages: pageCount,
                    currentPage: selectedPage,
                    selectedColor: .indigo,
                    normalColor: .secondary.opacity(0.25)
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)

                Picker("当前页", selection: $selectedPage) {
                    ForEach(0..<pageCount, id: \.self) { page in
                        Text((page + 1).formatted()).tag(page)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }
}

struct ScaleRulerDemo: View {
    @State private var value = 15.0

    var body: some View {
        Form {
            Section {
                LabeledContent("选中刻度") {
                    Text(value, format: .number.precision(.fractionLength(0)))
                        .monospacedDigit()
                }

                ScaleRuler(selectedValue: $value, minValue: 0, maxValue: 30)
                    .rulerAxis(.horizontal)
                    .rulerTickAlignment(.center)
                    .rulerTickSpacing(13)
                    .rulerMajorTickColor(.primary)
                    .rulerMinorTickColor(.secondary)
                    .rulerLabelAlignment(.bottom)
                    .rulerLabelFont(.caption.monospacedDigit())
                    .rulerLabelColor(.secondary)
                    .rulerIndicatorColor(.indigo)
                    .rulerIndicatorSize(CGSize(width: 2, height: 48))
                    .frame(height: 68)
            } footer: {
                Text("左右滑动刻度尺")
            }
        }
    }
}

struct CustomPickerDemo: View {
    @State private var selected = "中杯"
    private let sizes = ["小杯", "中杯", "大杯", "超大杯"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GroupBox {
                VStack(spacing: 8) {
                    LabeledContent("当前尺寸", value: selected)
                    Divider()
                    CustomPicker(selection: $selected, data: sizes) { size in
                        Text(size)
                    }
                    .pickerFont(.title3.weight(.semibold))
                    .pickerForegroundColor(.primary)
                    .pickerItemSize(46)
                    .pickerEdgeScale(0.8)
                    .pickerMinOpacity(0.6)
                    .pickerGradientHeight(0)
                    .frame(height: 144)
                }
            }

            Text("上下滑动或点按选项")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct BinarySwitcherDemo: View {
    @State private var selected: SwitchOption = .daily

    var body: some View {
        Form {
            BinarySwitcher(selectedOption: $selected, selectedColor: .indigo)
            LabeledContent("选中选项", value: selected.displayName)
        }
    }

    private nonisolated enum SwitchOption: String, BinarySwitchable {
        case daily = "日视图"
        case weekly = "周视图"

        var displayName: String { rawValue }
    }
}

struct CarouselDemo: View {
    @State private var currentPage = 0
    @ScaledMetric(relativeTo: .title2) private var cardHeight: CGFloat = 216

    private let cards = [
        Card(title: "点按居中", detail: "轻点两侧露出的卡片，将它移到正中。", tint: .blue),
        Card(title: "横滑换页", detail: "左右滑动，继续浏览前后的卡片。", tint: .teal),
        Card(title: "缩放预览", detail: "当前卡片居中放大，两侧保留预览。", tint: .indigo),
        Card(title: "窗口适配", detail: "展开或折叠时，继续停在当前卡片。", tint: .orange)
    ]

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 16) {
                    ScalableCarouselView(
                        itemCount: cards.count,
                        currentPage: $currentPage,
                        cardWidth: min(geometry.size.width * 0.72, 420),
                        spacing: 12,
                        minScale: 0.93
                    ) { index in
                        cardView(for: cards[index])
                    }
                    .frame(height: cardHeight)

                    PageIndicatorView(
                        totalPages: cards.count,
                        currentPage: currentPage,
                        selectedColor: .primary,
                        normalColor: .secondary.opacity(0.32),
                        selectedSize: CGSize(width: 7, height: 7),
                        normalSize: CGSize(width: 7, height: 7),
                        spacing: 8
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("当前页")
                    .accessibilityValue("第 \(currentPage + 1) 页，共 \(cards.count) 页")
                }
                .padding(.vertical, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private func cardView(for card: Card) -> some View {
        let shape = RoundedRectangle(cornerRadius: 28)

        return VStack(alignment: .leading, spacing: 8) {
            Text(card.title)
                .font(.title2.bold())
                .foregroundStyle(.primary)

            Text(card.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .background {
            shape.fill(
                LinearGradient(
                    colors: [card.tint.opacity(0.19), Color(uiColor: .secondarySystemGroupedBackground)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        .overlay {
            shape.strokeBorder(.primary.opacity(0.08))
        }
        .accessibilityElement(children: .combine)
    }

    private struct Card {
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
        let tint: Color
    }
}
