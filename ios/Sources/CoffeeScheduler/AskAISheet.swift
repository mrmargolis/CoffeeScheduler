import CoffeeCore
import SwiftUI
import UIKit

/// Ask AI what order to drink the bags in, and which to split or freeze:
/// send it the list, then paste its reply and look over the plan before the
/// queue takes it.
struct AskAISheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// The AI's reply, as pasted; nil until then.
    @State private var reply: String?
    @State private var copied = false
    @State private var error: String?

    init(reply: String? = nil) {
        _reply = State(initialValue: reply)
    }

    var body: some View {
        // Read again whenever the bags change, as they can while the AI's app is open
        let reading = reply.map { text in Result { try QueueAdvice.proposal(from: text, beans: model.activeBeans, today: model.today) } }
        let proposal = try? reading?.get()
        Form {
            Group {
                sendSection
                pasteSection(failure: reading?.failure)
                if let proposal { ProposalSection(proposal: proposal) }
                if let error { Section { warning(error) } }
            }
            .listRowBackground(Theme.card)
            .listRowSeparatorTint(Theme.hairline)
        }
        .themedList()
        .navigationTitle("Ask AI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Use order") {
                    guard let proposal else { return }
                    error = model.useProposal(proposal)
                    if error == nil { dismiss() }
                }
                .disabled(proposal?.isCurrent ?? true)
            }
        }
    }

    private var sendSection: some View {
        let prompt = model.queuePrompt
        return Section {
            ShareLink(item: prompt, preview: SharePreview("Coffee list for AI")) {
                Label("Share the list", systemImage: "square.and.arrow.up")
            }
            Button {
                UIPasteboard.general.string = prompt
                copied = true
            } label: {
                Label(copied ? "Copied" : "Copy the list", systemImage: copied ? "checkmark" : "doc.on.doc")
            }
        } header: {
            Text("1. Send your coffees")
        } footer: {
            Text("Share it to an AI app like Claude or ChatGPT, or copy it into a chat. It asks for an order, and which bags to split or freeze.")
        }
    }

    private func pasteSection(failure: (any Error)?) -> some View {
        Section {
            PasteButton(payloadType: String.self) { texts in
                reply = texts.first
                error = nil
            }
            .buttonBorderShape(.capsule)
            .tint(Theme.accent)
            if let failure { warning(failure.localizedDescription) }
        } header: {
            Text("2. Bring back the order")
        } footer: {
            Text("Copy the AI's reply, or just the code block at the end of it. Nothing changes until you tap Use order.")
        }
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.gapText)
    }
}

extension Result {
    fileprivate var failure: Failure? {
        if case .failure(let error) = self { return error }
        return nil
    }
}

/// The order a reply gives, a row per bag, and anything that didn't match.
private struct ProposalSection: View {
    @Environment(AppModel.self) private var model
    let proposal: QueueProposal

    var body: some View {
        let runs = model.runs(trying: proposal)
        Section {
            ForEach(Array(proposal.parts.enumerated()), id: \.element.id) { index, part in
                row(part, position: index + 1, run: runs[part.id])
            }
        } header: {
            Text("New order")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if proposal.isCurrent { Text("Your queue is in this order already.") }
                if !proposal.unusable.isEmpty {
                    Text("Can't be done, so left out: \(proposal.unusable.joined(separator: ", ")).")
                }
                if !proposal.unknown.isEmpty {
                    Text("Not in your queue, so left out: \(proposal.unknown.joined(separator: ", ")).")
                }
                if !inFreezer.isEmpty {
                    Text("In the freezer with no thaw date, so not in the order: \(inFreezer.joined(separator: ", ")).")
                }
            }
        }
    }

    /// Bags in the freezer with no date to come out, which the AI was told to leave out.
    private var inFreezer: [String] {
        model.activeBeans.filter { $0.isFrozen && $0.plannedThawDate?.isEmpty != false }.map(\.name)
    }

    private func row(_ part: QueuePart<Bean>, position: Int, run: BagRun?) -> some View {
        HStack(spacing: 12) {
            if part.isRest {
                RestTile(order: position, color: model.rail(part.bean.roaster), size: 32)
            } else {
                QueueTile(order: position, color: model.rail(part.bean.roaster), isSolid: model.isOnGrinder(part), size: 32)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(part.bean.name).font(.headline).lineLimit(1)
                Text(detail(part)).font(.footnote).foregroundStyle(Theme.text2)
                ageText(part, run: run).font(.footnote).monospacedDigit()
                if !part.isRest, let plan = proposal.plans[part.bean.id] { change(plan, to: part.bean) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The split or freeze that comes with the order, in gold as it's new.
    private func change(_ plan: BagPlan, to bean: Bean) -> some View {
        let (text, icon) =
            switch plan {
            case .split(let grams): ("Split: \(Format.grams(grams)) g kept for later", "pause.circle")
            case .freezeLast(let grams): ("Freeze the last \(Format.grams(grams)) g", "snowflake")
            case .freeze(let date): ("Freeze today, until \(Format.shortDay(date))", "snowflake")
            }
        // Not a Label: in a list that spaces its icon out like a row's
        return HStack(spacing: 5) {
            Image(systemName: icon).accessibilityHidden(true)
            Text(text)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Theme.accent)
    }

    /// "Age day 18–32", in the queue's warning colour once its last cup is
    /// old, and for a part that ends with the rest of the bag frozen, when:
    /// "Age day 18–32 · freezes last 100 g Jan 12". "Not scheduled" for a
    /// part the schedule doesn't reach.
    private func ageText(_ part: QueuePart<Bean>, run: BagRun?) -> Text {
        guard let run, let age = part.bean.ageRange(start: run.start, finish: run.end, today: model.today) else {
            return Text("Not scheduled").foregroundStyle(Theme.text2)
        }
        var text = "Age \(Format.ages(age))"
        if let grams = frozenGrams(part) { text += " · freezes last \(Format.grams(grams)) g \(Format.shortDay(run.end))" }
        return Text(text).foregroundStyle(age.finish > BeanDetail.oldFinishAge ? Theme.gapText : Theme.text2)
    }

    /// What goes in the freezer once the part is drunk: the bag's last part,
    /// when it's set to freeze what's left.
    private func frozenGrams(_ part: QueuePart<Bean>) -> Double? {
        guard part.until == nil, !part.bean.isFrozen, let after = part.bean.freezeAfterGrams else { return nil }
        return part.bean.weightGrams - after
    }

    /// "Onyx · thaws Oct 27", "Square Mile · not in the reply".
    private func detail(_ part: QueuePart<Bean>) -> String {
        var details = part.bean.roaster.isEmpty ? [] : [part.bean.roaster]
        if part.isRest { details.append("rest after \(Format.grams(part.startGrams)) g") }
        if part.bean.isFrozen, proposal.plans[part.bean.id] == nil, let thaw = part.bean.plannedThawDate {
            details.append("thaws \(Format.shortDay(thaw))")
        }
        if proposal.leftOut.contains(part.id) { details.append("not in the reply") }
        return details.joined(separator: " · ")
    }
}

extension AppModel {
    /// The message that asks the AI for an order.
    var queuePrompt: String {
        QueueAdvice.prompt(beans: activeBeans, settings: settings, skipRanges: skipRanges, today: today)
    }
}
