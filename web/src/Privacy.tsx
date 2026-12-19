import { Brand } from "./App";

export default function Privacy() {
  return (
    <>
      <header>
        <Brand href="/" />
      </header>
      <main className="page">
        <h1>
          Privacy <em>&amp; support</em>
        </h1>
        <section id="privacy">
          <h2>Privacy policy</h2>
          <small>Effective December 18, 2026</small>
          <p>
            Still does not collect, store or share any personal data. The app has no accounts, analytics,
            advertising or tracking, and it makes no network connections.
          </p>
          <h3>On your Mac</h3>
          <p>
            Your settings, such as session lengths and timer position, are saved only on your Mac. The current
            timer and session count are cleared when you quit. If you allow notifications, Still creates them
            on your Mac to tell you when a session ends.
          </p>
          <h3>Downloads and this website</h3>
          <p>
            This website uses no cookies or analytics. Its hosting provider may process standard request
            details, such as your IP address, to deliver the page. Apple handles App Store downloads and
            GitHub handles disk image downloads, each under its own privacy policy. If you share analytics
            with app developers in macOS, Apple may provide us with crash reports and usage statistics.
          </p>
          <h3>Changes</h3>
          <p>If this policy changes, the new version and its effective date will appear on this page.</p>
        </section>
        <section id="support">
          <h2>Support</h2>
          <p>
            For help, bug reports or privacy questions,{" "}
            <a href="https://github.com/mycodecrafting/still-pomodoro/issues">open an issue on GitHub</a>.
            Issues are public, so please leave out personal information. You may also find an answer in the{" "}
            <a href="/#faq">FAQ</a>.
          </p>
        </section>
      </main>
      <footer>
        <Brand href="/" />
      </footer>
    </>
  );
}
