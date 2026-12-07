import STARUI
import SwiftUI

struct OnboardingMultiSelectDemo: View {
    @ScaledMetric(relativeTo: .headline) private var buttonHeight: CGFloat = 56

    @StoredState private var selection: Set<Int> = []
    @StoredState private var showsSelection = false

    private let backgroundColor = Color("#FAF8F5")
    private let options: [Option] = [
        .init(id: 1, title: "Landmarks & Local Culture"),
        .init(id: 2, title: "Food & Dining"),
        .init(id: 3, title: "Photography"),
        .init(id: 4, title: "Nature & Outdoors"),
        .init(id: 5, title: "Museums & Art"),
        .init(id: 6, title: "Shopping"),
        .init(id: 7, title: "Nightlife"),
        .init(id: 8, title: "Relaxation")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            content
            BottomActionGradient(color: backgroundColor)
            footer
        }
        .background(backgroundColor.ignoresSafeArea())
        .alert("Your selections", isPresented: $showsSelection) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: selectedTitles)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("What kind of travel experiences do you value most?")
                .font(.system(.title, design: .serif, weight: .semibold))
                .foregroundStyle(Color("#1D1B19"))
                .padding(.horizontal, 24)
                .padding(.top, 20)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(options) { option in
                        OnboardingOptionRow(
                            option.title,
                            icon: Image(.Onboarding.Questions.classicAttractions),
                            isSelected: selection.contains(option.id)
                        ) {
                            if selection.remove(option.id) == nil {
                                selection.insert(option.id)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 36)
                // 按钮加上下 12 / 6 点留白，最后一项滚到按钮上方后再留 20 点。
                .padding(.bottom, buttonHeight + 38)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var footer: some View {
        Button("Continue") {
            showsSelection = true
        }
        .buttonStyle(ContinueButtonStyle(height: buttonHeight))
        .disabled(selection.isEmpty)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 6)
    }

    private var selectedTitles: String {
        options
            .filter { selection.contains($0.id) }
            .map { String(localized: $0.title) }
            .joined(separator: "\n")
    }

    private struct ContinueButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled

        let height: CGFloat

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.system(.headline, design: .serif, weight: .semibold))
                .foregroundStyle(isEnabled ? Color("#FFFFFF") : Color("#7D756D"))
                .frame(maxWidth: .infinity, minHeight: height)
                .background(isEnabled ? Color("#1D1B19") : Color("#ECEAE3"), in: Capsule())
                .contentShape(Capsule())
        }
    }

    private struct Option: Identifiable {
        let id: Int
        let title: LocalizedStringResource
    }
}
