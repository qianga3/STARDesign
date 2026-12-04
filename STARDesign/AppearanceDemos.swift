import Foundation
import STARUI
import SwiftUI
import UniformTypeIdentifiers

struct GradientForegroundDemo: View {
    @State private var warm = false

    var body: some View {
        Form {
            Text("STARUI")
                .font(.largeTitle.weight(.black))
                .gradientForeground(stops: [
                    .init(color: warm ? .orange : .blue, location: 0),
                    .init(color: warm ? .pink : .purple, location: 1)
                ])
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)

            Toggle("切换暖色渐变", isOn: $warm)
        }
    }
}

struct CustomBackgroundDemo: View {
    @State private var style: CustomBackgroundStyle = .fixed

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("背景行为", selection: $style) {
                    Text("固定").tag(CustomBackgroundStyle.fixed)
                    Text("跟随").tag(CustomBackgroundStyle.scroll)
                    Text("吸顶").tag(CustomBackgroundStyle.stickyTop)
                    Text("拉伸").tag(CustomBackgroundStyle.stretchyTop)
                }
                .pickerStyle(.segmented)
                .padding(8)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                Text("上下滚动或下拉顶部，比较背景变化")
                    .font(.footnote)
                    .padding(8)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))

                ForEach(1...15, id: \.self) { row in
                    Text("内容 \(row)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .customBackground(height: 330, style: style) {
            LinearGradient(colors: [.indigo, .cyan.opacity(0.45)], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct MediaBackgroundDemo: View {
    enum Kind {
        case image
        case video

        var pickerTitle: String {
            switch self {
            case .image: "选择图片"
            case .video: "选择视频"
            }
        }

        var contentType: UTType {
            switch self {
            case .image: .image
            case .video: .movie
            }
        }
    }

    let kind: Kind

    @State private var isImporting = false
    @State private var selection: URL?
    @State private var isAccessing = false
    @State private var errorMessage: String?

    var body: some View {
        sample
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [kind.contentType], onCompletion: selectFile)
            .onDisappear(perform: releaseSelection)
    }

    @ViewBuilder
    private var sample: some View {
        switch kind {
        case .image:
            controls
                .customImageBackground(url: selection, height: 370)
        case .video:
            if let selection {
                controls.modifier(CustomVideoBackgroundModifier(url: selection))
            } else {
                controls
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            Button(kind.pickerTitle) { isImporting = true }
                .buttonStyle(.borderedProminent)
            if let selection {
                Text(selection.lastPathComponent)
                    .lineLimit(1)
                Button("移除背景", action: releaseSelection)
            } else {
                Text("从「文件」选择媒体以预览背景")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private func selectFile(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            guard FileManager.default.fileExists(atPath: url.path) else {
                if accessing { url.stopAccessingSecurityScopedResource() }
                errorMessage = "找不到选中的文件"
                return
            }

            releaseSelection()
            selection = url
            isAccessing = accessing
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func releaseSelection() {
        if isAccessing { selection?.stopAccessingSecurityScopedResource() }
        isAccessing = false
        selection = nil
    }
}
