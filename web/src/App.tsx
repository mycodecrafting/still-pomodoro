import { useRef } from "react";
import logo from "./assets/still.svg";
import { InstallDialog } from "./InstallDialog";
import { TimerDemo } from "./TimerDemo";

function Brand() {
  return (
    <a className="brand" href="#top">
      <img src={logo} alt="" />
      Still
    </a>
  );
}

function HowItWorks() {
  return (
    <section id="how">
      <h2>
        How it <em>works</em>
      </h2>
      <div className="steps">
        <article>
          <svg viewBox="0 0 40 40" aria-hidden="true">
            <path d="M15 5a16 16 0 1 0 10 0" />
            <circle cx="20" cy="20" r="4" fill="currentColor" />
          </svg>
          <h3>Settle in.</h3>
          <p>
            Pick an edge on any display. Press play for 25 minutes of focus, or set your own pace in Settings.
          </p>
        </article>
        <article>
          <svg viewBox="0 0 40 40" aria-hidden="true">
            <path d="M2 9h36M4 9c6 0 1 12 10 12h12c9 0 4-12 10-12M12 27h16" />
          </svg>
          <h3>Let it recede.</h3>
          <p>
            Move your pointer away for five seconds. Still tucks into the bezel, leaving a line of light that
            shortens with time. Hover to peek.
          </p>
        </article>
        <article>
          <svg viewBox="0 0 40 40" aria-hidden="true">
            <path d="M3 20h21a5 5 0 1 0-5-5M9 14h2a4 4 0 1 0-4-4M5 26h23a5 5 0 1 1-5 5" />
          </svg>
          <h3>Take a breath.</h3>
          <p>
            Still slides back out and turns mint. Take five minutes away from the screen, or fifteen after
            every fourth session.
          </p>
        </article>
      </div>
    </section>
  );
}

function FAQ({ showInstall }: { showInstall: () => void }) {
  return (
    <section id="faq">
      <h2>
        Questions<em>?</em>
      </h2>
      <div>
        <details>
          <summary>How do I install Still?</summary>
          <p>
            Still runs on macOS 13 or later. It’s available as Swift source, so you’ll need Xcode to build the
            app on your Mac.{" "}
            <button aria-haspopup="dialog" onClick={showInstall}>
              Get the source and instructions
            </button>
          </p>
        </details>
        <details>
          <summary>Can I change the timing?</summary>
          <p>
            Yes. Open Settings from the timer’s menu to adjust focus and break lengths, choose how many
            sessions come before a long break, and turn on automatic starts, notifications or a chime.
          </p>
        </details>
        <details>
          <summary>Will it work with my MacBook’s notch?</summary>
          <p>
            Yes. Still avoids the camera housing. You can slide the timer along any edge to keep the menu bar
            or Dock controls you use within reach.
          </p>
        </details>
        <details>
          <summary>What happens if my Mac goes to sleep?</summary>
          <p>
            Still counts the time your Mac spends asleep. Quitting the app resets the current session and
            cycle, but keeps your settings.
          </p>
        </details>
        <details>
          <summary>Does Still collect any data?</summary>
          <p>
            No. Still runs entirely on your Mac, with no account, tracking or network connection required.
          </p>
        </details>
      </div>
    </section>
  );
}

export default function App() {
  const dialog = useRef<HTMLDialogElement>(null);
  const showInstall = () => dialog.current?.showModal();
  const getStill = (
    <button className="pill" aria-haspopup="dialog" onClick={showInstall}>
      <svg aria-hidden="true">
        <use href="#apple" />
      </svg>
      Get Still for Mac
    </button>
  );

  return (
    <>
      <svg width="0" height="0" style={{ position: "absolute" }} aria-hidden="true">
        <symbol id="apple" viewBox="0 0 24 24">
          <path
            fill="currentColor"
            d="M17 1c.1 2.5-2.1 5.3-4.8 5.1C12 3.6 14.5 1.1 17 1Zm3.7 7.5c-4.5 2.8-3.5 8.1.6 9.4-1 2.3-2.8 5.6-5 5.5-1.5 0-2.2-1-4.1-1-1.8 0-2.7 1-4 1C5 23.4 2 17 2 12.8c0-3.7 2.4-6.5 5.8-6.5 1.7 0 3.1 1.1 4.3 1.1 1 0 2.7-1.2 4.6-1.2 1.4 0 3 .6 4 2.3Z"
          />
        </symbol>
        <symbol id="edge" viewBox="0 0 20 20">
          <rect
            x="2"
            y="2"
            width="16"
            height="16"
            rx="4"
            fill="none"
            stroke="currentColor"
            strokeWidth="1.5"
          />
          <rect x="6" y="2" width="8" height="4" rx="1" fill="currentColor" />
        </symbol>
      </svg>
      <header>
        <Brand />
        <nav>
          <a href="#how">How it works</a>
          <a href="#faq">FAQ</a>
          <a href="https://github.com/mycodecrafting/still-pomodoro">GitHub</a>
          <button className="pill" aria-haspopup="dialog" onClick={showInstall}>
            Get Still{" "}
            <svg viewBox="0 0 16 16" aria-hidden="true">
              <path d="M3 13 13 3M3 3h10v10" stroke="currentColor" strokeWidth="1.7" fill="none" />
            </svg>
          </button>
        </nav>
      </header>
      <main>
        <section className="intro">
          <h1>
            Focus,{" "}
            <em>
              naturally.
              <svg viewBox="0 0 65 62" aria-hidden="true">
                <path
                  d="M6 26Q8 15 14 3M22 34Q33 22 47 15M31 50Q47 45 60 47"
                  fill="none"
                  stroke="#e69546"
                  strokeWidth="5"
                  strokeLinecap="round"
                />
              </svg>
            </em>
          </h1>
          <p>
            Still is a quiet Pomodoro timer for Mac. It lives at the edge of your screen and slips away while
            you work.
          </p>
          {getStill}
          <small>Free and open source · macOS 13 or later</small>
        </section>
        <TimerDemo />
        <HowItWorks />
        <FAQ showInstall={showInstall} />
      </main>
      <footer>
        <Brand />
        {getStill}
      </footer>
      <InstallDialog ref={dialog} />
    </>
  );
}
