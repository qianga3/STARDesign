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
    private let colors: [Color] = [.indigo, .blue, .teal, .purple]

    var body: some View {
        VStack(spacing: 18) {
            ScalableCarouselView(itemCount: colors.count, currentPage: $currentPage, cardWidth: 220) { index in
                Text("卡片 \(index + 1)")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(colors[index], in: RoundedRectangle(cornerRadius: 16))
            }
            .frame(height: 160)

            Text("第 \(currentPage + 1) 张，共 \(colors.count) 张")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.vertical)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
