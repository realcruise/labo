import SwiftUI
import UIKit

struct CallLogTextView: View {
    @State private var logText = ""
    @State private var copiedLog = false

    var body: some View {
        ScrollView {
            Text(logText)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .textSelection(.enabled)
        }
        .background(Color.white)
        .navigationTitle("调用日志")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            refresh()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    Button {
                        copyLogText()
                    } label: {
                        Label(copiedLog ? "已复制" : "复制", systemImage: copiedLog ? "checkmark" : "doc.on.doc")
                    }

                    Button("刷新") {
                        refresh()
                    }
                }
            }
        }
    }

    private func refresh() {
        logText = CallLogStore.readToday()
        copiedLog = false
    }

    private func copyLogText() {
        UIPasteboard.general.string = logText
        copiedLog = true
    }
}
