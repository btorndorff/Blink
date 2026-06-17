import BlinkCore
import SwiftUI

struct AnkiReviewView: View {
  @EnvironmentObject private var model: AppModel
  @ObservedObject var session: ReviewSession

  var body: some View {
    VStack(spacing: 18) {
      header

      ZStack {
        RoundedRectangle(cornerRadius: 8)
          .fill(Color(nsColor: .textBackgroundColor))
          .shadow(radius: 22, y: 6)

        if let card = session.currentCard {
          CardWebView(html: CardHTMLBuilder.html(for: card, phase: session.phase))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .accessibilityIdentifier("blink.break.cardWebView")
        } else {
          doneView
        }
      }
      .frame(maxWidth: 980, maxHeight: 620)
      .padding(.horizontal, 48)

      controls

      VStack(spacing: 6) {
        ProgressView(value: session.progress)
          .frame(maxWidth: 720)
        Text(model.remainingBreakText)
          .font(.system(.caption, design: .monospaced))
          .foregroundStyle(.secondary)
      }
    }
    .padding(32)
  }

  private var header: some View {
    VStack(spacing: 6) {
      Text("Blink")
        .font(.system(size: 28, weight: .semibold))
      Text("Card \(min(session.currentIndex + 1, max(session.cards.count, 1))) of \(session.cards.count)")
        .foregroundStyle(.secondary)
    }
    .foregroundStyle(.white)
  }

  private var controls: some View {
    HStack(spacing: 12) {
      if session.phase == .question {
        Button {
          model.showAnswer()
        } label: {
          Label("Show Answer", systemImage: "eye")
        }
        .keyboardShortcut(.space, modifiers: [])
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("blink.break.showAnswer")
      } else if session.phase == .answer {
        ratingButton("Again", systemImage: "arrow.counterclockwise", ease: 1, key: "1")
        ratingButton("Hard", systemImage: "minus.circle", ease: 2, key: "2")
        ratingButton("Good", systemImage: "checkmark", ease: 3, key: "3")
        ratingButton("Easy", systemImage: "sparkles", ease: 4, key: "4")
      } else {
        Button("Done") {
          Task { await model.endBreak(completedNaturally: true) }
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("blink.break.done")
      }

      Divider()
        .frame(height: 24)

      Button {
        Task { await model.snoozeActiveBreak() }
      } label: {
        Label("Snooze", systemImage: "clock")
      }
      .accessibilityIdentifier("blink.break.snooze")

      Button(role: .destructive) {
        Task { await model.endBreak() }
      } label: {
        Label("End", systemImage: "xmark")
      }
      .accessibilityIdentifier("blink.break.end")
    }
    .controlSize(.large)
  }

  private var doneView: some View {
    VStack(spacing: 8) {
      Image(systemName: "checkmark.circle.fill")
        .font(.system(size: 54))
        .foregroundStyle(.green)
      Text("Nice work")
        .font(.title)
      Text("\(session.cards.count) cards reviewed")
        .foregroundStyle(.secondary)
    }
  }

  private func ratingButton(_ title: String, systemImage: String, ease: Int, key: KeyEquivalent) -> some View {
    Button {
      model.rateCurrent(ease: ease)
    } label: {
      Label(title, systemImage: systemImage)
    }
    .keyboardShortcut(key, modifiers: [])
    .accessibilityIdentifier("blink.break.rate.\(ease)")
  }
}
