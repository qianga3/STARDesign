import STARCore
import STARUI
import SwiftUI
import UIKit

struct CustomNavigationBarDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var backgroundStyle: CustomNavigationBarBackgroundStyle = .gradient

    private let pageBackground = Color(uiColor: .systemBackground)
    private let rowTints: [Color] = [.pink, .orange, .teal, .purple, .blue]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("向上滚动查看导航栏背景变化")
                    .font(.title2.bold())
                ForEach(0..<16, id: \.self) { row in
                    let tint = rowTints[row % rowTints.count]
                    Text("列表内容 \(row + 1)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(tint.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .customNavigationBar(
            title: "CustomNavigationBar",
            leading: { Button("返回") { dismiss() } },
            config: CustomNavigationBarConfig(
                titleColor: .primary,
                backgroundColors: [ pageBackground],
                horizontalPadding: 14,
                initialBackgroundOpacity: 0.7,
                backgroundStyle: backgroundStyle
            )
        )
        .safeAreaInset(edge: .bottom, spacing: 0) {
            backgroundStylePicker
        }
        .background(pageBackground, ignoresSafeAreaEdges: .all)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var backgroundStylePicker: some View {
        Picker("Navigation Bar Background", selection: $backgroundStyle) {
            Text("Gradient").tag(CustomNavigationBarBackgroundStyle.gradient)
            Text("Clear").tag(CustomNavigationBarBackgroundStyle.clear)
            Text("Frosted").tag(CustomNavigationBarBackgroundStyle.frosted)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(pageBackground)
    }
}

struct AlertDemo: View {
    let inWindow: Bool
    @State private var modal = AlertModal()
    @State private var window: UIWindow?
    @State private var result = "尚未选择"

    var body: some View {
        Form {
            Button("显示确认弹窗", action: show)
            LabeledContent("操作结果", value: result)
        }
        .overlay {
            if !inWindow {
                SystemAlertView(modal: modal)
                    .allowsHitTesting(modal.isPresented)
            }
        }
        .onDisappear {
            modal.dismiss()
            window?.isHidden = true
            window?.rootViewController = nil
            window = nil
        }
    }

    private func show() {
        modal.present(config: AlertConfiguration(
            title: "保存更改？",
            message: "选择之后，详情页会显示你的操作。",
            actions: [
                AlertAction(title: "取消", role: .cancel) { result = "已取消" },
                AlertAction(title: "保存") { result = "已保存" }
            ]
        ))

        if inWindow {
            if let window {
                window.isHidden = false
            } else {
                window = makeDemoWindow { window in
                    AlertWindowRootView(modal: modal, window: window) { SystemAlertView(modal: $0) }
                }
            }
        }
    }
}

struct ToastDemo: View {
    let inWindow: Bool
    @State private var modal = ToastModal()
    @State private var window: UIWindow?

    var body: some View {
        Form {
            Section {
                Button("显示成功提示") { show(.success, title: "保存成功") }
                Button("显示错误提示") { show(.error, title: "保存失败，请重试") }
                Button("关闭提示") { modal.dismiss() }
            } footer: {
                Text("提示会在 2.5 秒后自动消失。")
            }
        }
        .overlay {
            if !inWindow {
                SystemToastView(modal: modal)
                    .allowsHitTesting(false)
            }
        }
        .onDisappear {
            modal.dismiss()
            window?.isHidden = true
            window?.rootViewController = nil
            window = nil
        }
    }

    private func show(_ type: ToastType, title: String) {
        modal.present(config: ToastConfiguration(type: type, title: title, duration: 2.5))

        if inWindow {
            if let window {
                window.isHidden = false
            } else {
                window = makeDemoWindow { window in
                    ToastWindowRootView(modal: modal, window: window) { SystemToastView(modal: $0) }
                }
            }
        }
    }
}

struct ToastBannerDemo: View {
    @State private var modal = ToastModal()
    @State private var animation: ToastBannerAnimation = .drop
    @State private var updatesOpened = 0

    var body: some View {
        Form {
            Picker("Entrance animation", selection: $animation) {
                Text("Drop + fade").tag(ToastBannerAnimation.drop)
                Text("Fade").tag(ToastBannerAnimation.fade)
            }
            .pickerStyle(.segmented)

            Button("Simulate browsing update") {
                modal.presentBanner("updated the itinerary", avatarEmoji: "🌸", animation: animation)
            }
            Button("Simulate editing update") {
                modal.presentBanner(
                    "updated the itinerary",
                    avatarEmoji: "🌸",
                    animation: animation,
                    action: .init("View update") { updatesOpened += 1 }
                )
            }
            LabeledContent("Updates opened", value: updatesOpened.formatted())
        }
        .contentMargins(.top, 72, for: .scrollContent)
        .overlay(alignment: .top) {
            ToastBannerView(modal: modal)
        }
        .onDisappear { modal.dismiss() }
    }
}

private func makeDemoWindow<Content: View>(content: (UIWindow) -> Content) -> UIWindow? {
    guard let scene = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive }) else {
        return nil
    }

    let window = UIWindow(windowScene: scene)
    window.windowLevel = .alert + 1
    let hostingController = UIHostingController(rootView: content(window))
    hostingController.view.backgroundColor = .clear
    window.rootViewController = hostingController
    window.isHidden = false
    return window
}

struct PresentationDemo: View {
    @State private var helper = PresentationHelper()

    var body: some View {
        Form {
            Button("打开半屏弹层") {
                helper.present("半屏弹层", as: .sheet)
            }
            Button("打开全屏弹层") {
                helper.present("全屏弹层", as: .fullScreenCover)
            }
        }
        .background {
            PresentationRootView(helper: helper, viewMapper: DemoPresentationMapper(helper: helper))
        }
    }

    private struct DemoPresentationMapper: PresentationViewMapping {
        let helper: PresentationHelper

        func view(for viewType: AnyHashable) -> some View {
            VStack(spacing: 20) {
                Text(viewType.base as? String ?? "弹层")
                    .font(.title2.bold())
                Button("关闭") { helper.dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding()
            .presentationDetents([.medium, .large])
        }
    }
}

struct AppLogViewerDemo: View {
    private let logger = AppLogger(category: "STARUI Demo")

    var body: some View {
        AppLogViewerView()
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button("写入示例日志", action: addLogs)
                }
            }
            .onAppear {
                if AppLogger.currentLogs().isEmpty {
                    addLogs()
                }
            }
    }

    private func addLogs() {
        logger.info("已打开 STARUI 示例")
        logger.warning("这是可按级别筛选的示例警告")
        logger.error("这是可以展开查看和删除的示例错误")
    }
}
