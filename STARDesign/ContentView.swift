import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("控件") {
                    links([.progress, .indicator, .ruler, .picker, .switcher, .carousel, .onboardingMultiSelect])
                }

                Section("导航与弹层") {
                    links([.navigationBar, .alert, .bottomAlertWindow, .toast, .toastWindow, .toastBanner, .presentation, .logs])
                }

                Section("交互示例") {
                    links([.tripDetail, .linkedPaging])
                }

                Section("外观") {
                    links([.gradient, .background, .imageBackground, .videoBackground])
                }
            }
            .navigationTitle("STARUI")
            .navigationDestination(for: DemoComponent.self) { component in
                component.detail
                    .navigationTitle(component.rawValue)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .tint(.indigo)
    }

    private func links(_ components: [DemoComponent]) -> some View {
        ForEach(components, id: \.self) { component in
            NavigationLink(value: component) {
                Text(component.rawValue)
            }
        }
    }
}

private enum DemoComponent: String {
    case progress = "ProgressBar"
    case indicator = "PageIndicatorView"
    case ruler = "ScaleRuler"
    case picker = "CustomPicker"
    case switcher = "BinarySwitcher"
    case carousel = "ScalableCarouselView"
    case onboardingMultiSelect = "OB Multi-Select"
    case tripDetail = "TripDetail"
    case linkedPaging = "LinkedPagingView"
    case navigationBar = "CustomNavigationBar"
    case alert = "SystemAlertView"
    case bottomAlertWindow = "Bottom Alert Window"
    case toast = "SystemToastView"
    case toastWindow = "ToastWindowRootView"
    case toastBanner = "ToastBannerView"
    case presentation = "PresentationRootView"
    case logs = "AppLogViewerView"
    case gradient = "gradientForeground"
    case background = "customBackground"
    case imageBackground = "customImageBackground"
    case videoBackground = "customVideoBackground"

    @ViewBuilder
    var detail: some View {
        switch self {
        case .progress: ProgressBarDemo()
        case .indicator: PageIndicatorDemo()
        case .ruler: ScaleRulerDemo()
        case .picker: CustomPickerDemo()
        case .switcher: BinarySwitcherDemo()
        case .carousel: CarouselDemo()
        case .onboardingMultiSelect: OnboardingMultiSelectDemo()
        case .tripDetail: TripDetailDemo()
        case .linkedPaging: LinkedPagingDemoView()
        case .navigationBar: CustomNavigationBarDemo()
        case .alert: AlertDemo()
        case .bottomAlertWindow: BottomAlertDemosView()
        case .toast: ToastDemo(inWindow: false)
        case .toastWindow: ToastDemo(inWindow: true)
        case .toastBanner: ToastBannerDemo()
        case .presentation: PresentationDemo()
        case .logs: AppLogViewerDemo()
        case .gradient: GradientForegroundDemo()
        case .background: CustomBackgroundDemo()
        case .imageBackground: MediaBackgroundDemo(kind: .image)
        case .videoBackground: MediaBackgroundDemo(kind: .video)
        }
    }
}

#Preview {
    ContentView()
}
