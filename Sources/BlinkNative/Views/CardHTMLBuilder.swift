import BlinkCore
import Foundation

enum CardHTMLBuilder {
  static func html(for card: AnkiPreparedCard, phase: ReviewSession.Phase) -> String {
    let body = phase == .answer ? card.answer : card.question
    return """
      <!doctype html>
      <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <style>
            html, body {
              margin: 0;
              min-height: 100%;
              background: transparent;
              color: CanvasText;
            }
            body.card {
              box-sizing: border-box;
              min-height: 100vh;
              padding: 32px;
              display: flex;
              align-items: center;
              justify-content: center;
              text-align: center;
              font-family: -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif;
              font-size: 24px;
              line-height: 1.45;
            }
            img, video {
              max-width: 100%;
              height: auto;
            }
            .anki-audio {
              display: inline-flex;
              vertical-align: middle;
              margin: 4px 6px;
            }
            .anki-audio audio { display: none; }
            .anki-audio-btn {
              width: 34px;
              height: 34px;
              border-radius: 50%;
              border: 1px solid rgba(80, 80, 80, 0.35);
              background: rgba(255, 255, 255, 0.94);
              color: #222;
              cursor: pointer;
            }
            .anki-audio-btn::before {
              content: "▶";
              font-size: 13px;
            }
            .anki-audio-btn.playing::before {
              content: "Ⅱ";
            }
            \(card.css)
          </style>
        </head>
        <body class="card">
          <main>\(body)</main>
          <script>
            (() => {
              const wrappers = Array.from(document.querySelectorAll(".anki-audio"));
              const items = [];
              wrappers.forEach((wrap) => {
                const audio = wrap.querySelector("audio");
                if (!audio) return;
                const button = document.createElement("button");
                button.className = "anki-audio-btn";
                button.setAttribute("aria-label", "Play audio");
                wrap.insertBefore(button, audio);
                const item = { audio, button };
                items.push(item);
                const stopOthers = () => {
                  items.forEach((other) => {
                    if (other !== item && !other.audio.paused) {
                      other.audio.pause();
                      other.audio.currentTime = 0;
                    }
                  });
                };
                button.addEventListener("click", (event) => {
                  event.preventDefault();
                  if (audio.paused) {
                    stopOthers();
                    audio.play().catch(() => {});
                  } else {
                    audio.pause();
                  }
                });
                audio.addEventListener("play", () => button.classList.add("playing"));
                audio.addEventListener("pause", () => button.classList.remove("playing"));
                audio.addEventListener("ended", () => button.classList.remove("playing"));
              });
              const chain = (index) => {
                if (index >= items.length) return;
                const audio = items[index].audio;
                const next = () => {
                  audio.removeEventListener("ended", next);
                  chain(index + 1);
                };
                audio.addEventListener("ended", next);
                audio.play().catch(() => next());
              };
              chain(0);
            })();
          </script>
        </body>
      </html>
      """
  }
}
