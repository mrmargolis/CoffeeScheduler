import SwiftUI
import UIKit

/// Between photos of a bag: the one just taken, and whether to take another.
struct NextPhotoPrompt: View {
    let photo: UIImage
    /// How many have been taken.
    let count: Int
    let onAnother: () -> Void
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
                .frame(width: 180, height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .accessibilityHidden(true)
            Text(count == 1 ? "Got it" : "Got \(count) photos")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.text)
            Text("The roast date and weight are often on the back.")
                .font(.subheadline)
                .foregroundStyle(Theme.text2)
                .multilineTextAlignment(.center)
            Spacer()
            Button(action: onAnother) {
                Label(count == 1 ? "Photograph the other side" : "Take another", systemImage: "camera.fill")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Theme.ground)
            Button(action: onDone) {
                Text("Done").font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.bordered)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.ground)
    }
}
