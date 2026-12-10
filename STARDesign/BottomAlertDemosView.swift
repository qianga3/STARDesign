import STARUI
import SwiftUI

/// 用同一套弹层演示三层交互以及上下位置和转场。
struct BottomAlertDemosView: View {
    @State private var windowPresenter = BottomAlertPresenter(backgroundBlurRadius: 2.5)
    @State private var overlayPresenter = BottomAlertPresenter(
        displayMode: .overlay,
        backgroundBlurRadius: 2.5
    )
    @State private var displayMode: BottomAlertDisplayMode = .window
    @State private var position: VerticalEdge = .bottom
    @State private var appearFrom: VerticalEdge = .bottom
    @State private var disappearTo: VerticalEdge = .bottom

    private var presenter: BottomAlertPresenter {
        displayMode == .window ? windowPresenter : overlayPresenter
    }

    var body: some View {
        contentView
            .background(Color(.Colors.itineraryDateBackground).ignoresSafeArea())
            .bottomAlert(presenter: presenter)
            .navigationTitle("Bottom Alert Window")
            .navigationBarTitleDisplayMode(.inline)
    }

    private var contentView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Button {
                    presenter.show { BottomAlertDemoLayer(level: 1) }
                } label: {
                    DemoMenuLabel(title: "打开第一层")
                }
                .buttonStyle(.plain)

                Picker("Display mode", selection: $displayMode) {
                    Text("Window").tag(BottomAlertDisplayMode.window)
                    Text("Overlay").tag(BottomAlertDisplayMode.overlay)
                }
                .pickerStyle(.segmented)

                Divider()
                transitionControls
            }
            .padding(24)
        }
    }

    private var transitionControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Positions and Transitions")
                .font(.headline)

            edgePicker("Position", selection: $position)
            edgePicker("Appear from", selection: $appearFrom)
            edgePicker("Disappear to", selection: $disappearTo)

            Button("Show Popup") {
                presenter.show(position: position, appearFrom: appearFrom, disappearTo: disappearTo) {
                    BottomAlertTransitionDemo(position: position)
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func edgePicker(_ title: LocalizedStringKey, selection: Binding<VerticalEdge>) -> some View {
        LabeledContent(title) {
            Picker(title, selection: selection) {
                Text("Top").tag(VerticalEdge.top)
                Text("Bottom").tag(VerticalEdge.bottom)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(maxWidth: 160)
        }
    }
}

private struct BottomAlertTransitionDemo: View {
    @Environment(\.bottomAlertDragContext) private var drag

    let position: VerticalEdge

    var body: some View {
        VStack(spacing: 12) {
            Text(position == .top ? LocalizedStringKey("Top") : LocalizedStringKey("Bottom"))
                .font(.headline)
            Button("Close") { drag?.dismiss() }
                .buttonStyle(.bordered)
        }
        .padding(20)
        .frame(minWidth: 180)
        .background(Color(.Colors.itineraryDateSelectedText), in: .rect(cornerRadius: 16))
        .padding(16)
    }
}

private struct BottomAlertDemoLayer: View {
    @Environment(BottomAlertPresenter.self) private var presenter
    @Environment(\.bottomAlertDragContext) private var drag

    let level: Int

    var body: some View {
        BottomAlertPanel(height: height) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("第 \(level) 层")
                        .font(.title2.bold())
                    Spacer()
                    Button("关闭本层") { drag?.dismiss() }
                }

                if level < 3 {
                    Button(level == 1 ? "打开第二层" : "打开第三层") {
                        guard drag?.isTop == true else { return }
                        presenter.present { BottomAlertDemoLayer(level: level + 1) }
                    }
                    .buttonStyle(.borderedProminent)
                }

                if level == 2 {
                    BottomAlertScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(1...24, id: \.self) { number in
                                Text("列表项 \(number)")
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                Divider()
                            }
                        }
                    }
                } else if level == 3 {
                    BottomAlertDemoInput()
                    Button("关闭全部", action: presenter.dismissAll)
                }
            }
            .foregroundStyle(Color(.Colors.itineraryDateSelectedBackground))
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
    }

    private var height: CGFloat {
        switch level {
        case 1: 520
        case 2: 420
        default: 220
        }
    }
}

private struct BottomAlertDemoInput: View {
    @FocusState private var isFocused: Bool
    @State private var text = ""

    var body: some View {
        TextField("输入内容", text: $text)
            .textFieldStyle(.roundedBorder)
            .focused($isFocused)
            .submitLabel(.done)
            .onSubmit { isFocused = false }
            .task { isFocused = true }
    }
}

private struct DemoMenuLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .padding(.horizontal, 16)
            .background(Color(.Colors.itineraryDateSelectedText), in: .rect(cornerRadius: 16))
    }
}
