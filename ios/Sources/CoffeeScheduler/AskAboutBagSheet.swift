import CoffeeCore
import SwiftUI
import UIKit

/// Ask an AI app to read a bag the app read badly: send it the bag's photos,
/// then paste its reply, which corrects all but what was typed.
struct AskAboutBagSheet: View {
    let intake: BagIntake
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    sendSection
                    pasteSection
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
            }
        }
        .presentationBackground(Theme.ground)
    }

    private var sendSection: some View {
        Section {
            Button {
                ShareSheet.present(intake.images + [BagLabel.photoPrompt])
            } label: {
                Label(intake.images.count == 1 ? "Share the photo" : "Share the \(intake.images.count) photos", systemImage: "square.and.arrow.up")
            }
            Button {
                UIPasteboard.general.string = BagLabel.photoPrompt
                copied = true
            } label: {
                Label(copied ? "Copied" : "Copy the instructions", systemImage: copied ? "checkmark" : "doc.on.doc")
            }
        } header: {
            Text("1. Send the bag")
        } footer: {
            Text("Pick an AI app like Claude or ChatGPT, then send. The instructions go with the photos; copy them only if an app leaves them out.")
        }
    }

    private var pasteSection: some View {
        Section {
            PasteButton(payloadType: String.self) { texts in
                read(texts.first ?? "")
            }
            .buttonBorderShape(.capsule)
            .tint(Theme.accent)
            if let error {
                Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(Theme.gapText)
            }
        } header: {
            Text("2. Bring back the details")
        } footer: {
            Text("Copy the AI's reply, or just the code block at the end of it. It replaces everything but what you typed, and you can undo it.")
        }
    }

    private func read(_ reply: String) {
        do {
            let found = try BagLabel.details(inReply: reply, knownRoasters: model.roasters, today: DateUtils.today())
            intake.correct(with: found)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
