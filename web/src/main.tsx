import { StrictMode } from "react";
import { flushSync } from "react-dom";
import { createRoot } from "react-dom/client";
import App from "./App";
import Privacy from "./Privacy";
import "./style.css";

const privacy = /^\/privacy\/?$/.test(location.pathname);
if (privacy) document.title = "Privacy & support — Still";

// Render synchronously so the target of a #section link exists before scrolling to it.
flushSync(() =>
  createRoot(document.getElementById("root")!).render(
    <StrictMode>{privacy ? <Privacy /> : <App />}</StrictMode>,
  ),
);
document.getElementById(location.hash.slice(1))?.scrollIntoView();
