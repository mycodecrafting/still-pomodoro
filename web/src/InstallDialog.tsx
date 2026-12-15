import { useEffect, useRef, useState, type Ref } from "react";

const command = "./scripts/build.sh && open dist/Still.app";

export function InstallDialog({ ref }: { ref: Ref<HTMLDialogElement> }) {
  const code = useRef<HTMLElement>(null);
  const [message, setMessage] = useState("");

  useEffect(() => {
    if (!message) return;
    const timeout = setTimeout(() => setMessage(""), 2500);
    return () => clearTimeout(timeout);
  }, [message]);

  async function copy() {
    try {
      await navigator.clipboard.writeText(command);
      setMessage("Copied");
    } catch {
      if (code.current) window.getSelection()?.selectAllChildren(code.current);
      setMessage("Command selected — press ⌘C");
    }
  }

  return (
    <dialog ref={ref} id="install" aria-labelledby="install-title" onClose={() => setMessage("")}>
      <form method="dialog">
        <button aria-label="Close">×</button>
      </form>
      <h2 id="install-title">
        Get <em>Still</em>
      </h2>
      <p>Build Still on your Mac with macOS 13 or later and Xcode 15 or later.</p>
      <a className="pill" href="./Still.zip" download>
        Download source (.zip)
      </a>
      <p>Unzip the project. In Terminal, open the extracted folder and run</p>
      <pre>
        <code ref={code}>{command}</code>
      </pre>
      <button id="copy" onClick={copy} aria-live="polite">
        {message || "Copy command"}
      </button>
      <p>Move Still.app from the dist folder to Applications to keep it.</p>
    </dialog>
  );
}
