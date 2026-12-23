import AppKit
import SwiftUI

struct UsageMenu: View {
    @ObservedObject var state: StateModel

    private func symbol(_ name: String, tint: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .medium))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(tint, in: Circle())
            .accessibilityHidden(true)
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.system(size: 11, weight: .medium)).foregroundStyle(.primary.opacity(0.8))
    }

    private func quotaRow(_ w: Window) -> some View {
        HStack(spacing: 9) {
            symbol(w.windowDurationMins == 10080 ? "calendar" : "clock",
                   tint: w.remaining <= 15 ? .orange : .blue)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(w.name)
                    Spacer()
                    Text(Language.text("remaining", w.remaining)).monospacedDigit()
                }
                if let epoch = w.resetsAt {
                    let style = Date.FormatStyle().month().day().hour().minute().locale(.autoupdatingCurrent)
                    Text(Language.text("reset", Date(timeIntervalSince1970: epoch).formatted(style)))
                        .font(.system(size: 11)).foregroundStyle(.primary.opacity(0.8))
                }
                ProgressView(value: Double(w.remaining), total: 100)
                    .progressViewStyle(.linear).controlSize(.mini)
                    .tint(w.remaining <= 15 ? .orange : .blue)
                    .accessibilityHidden(true)
            }
        }.accessibilityElement(children: .combine)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 9) {
                symbol(state.fast ? "bolt.fill" : "terminal.fill", tint: .blue)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Codex").fontWeight(.semibold)
                    caption(Language.text(state.working ? "working" : "idle") + " · " + (state.fast ? "Fast" : Language.text("standard")))
                }
                Spacer()
                if let plan = state.quota?.plan, plan != "Codex" {
                    Text(plan).foregroundStyle(.primary.opacity(0.8))
                }
            }.accessibilityElement(children: .combine)
            Divider()
            HStack {
                Text(Language.text(state.working ? "model" : "lastModel")).foregroundStyle(.primary.opacity(0.8))
                Spacer()
                Text(state.conversation.title).lineLimit(1).minimumScaleFactor(0.85)
            }.accessibilityElement(children: .combine)
            HStack {
                Text(Language.text("reasoning")).foregroundStyle(.primary.opacity(0.8))
                Spacer()
                Text(state.conversation.reasoning)
            }.accessibilityElement(children: .combine)
            Divider()
            HStack {
                caption(Language.text("limits"))
                Spacer()
                if state.busy {
                    caption(Language.text("busy"))
                } else if let date = state.updated {
                    caption(Language.updated(date))
                }
            }
            if let q = state.quota {
                ForEach(Array(q.windows.enumerated()), id: \.offset) { _, window in
                    quotaRow(window)
                }
                if let credit = q.creditText {
                    HStack(spacing: 9) {
                        symbol("creditcard.fill", tint: .blue)
                        Text(Language.text("credits"))
                        Spacer()
                        Text(credit).monospacedDigit()
                    }
                }
                if q.display == "—" { Text(Language.text("empty")) }
            }
            if let error = state.error {
                Label(error, systemImage: "exclamationmark.triangle")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.system(size: NSFont.menuFont(ofSize: 0).pointSize))
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 5)
        .frame(width: 296).fixedSize(horizontal: false, vertical: true)
    }
}
