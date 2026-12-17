import { type CSSProperties, useEffect, useState } from "react";
import { useTimer } from "./useTimer";
import "./timer.css";

const edges = ["top", "right", "bottom", "left"] as const;
type Edge = (typeof edges)[number];

const vertical = (edge: Edge) => edge === "left" || edge === "right";

// Port of AttachmentShape.path: concave ears flare into the bezel, only the exposed corners are rounded.
function shape(edge: Edge, inset = 0, open = false) {
  const v = vertical(edge),
    W = v ? 64 : 248,
    H = v ? 224 : 52;
  const length = (v ? H : W) - inset * 2,
    depth = (v ? W : H) - inset * 2;
  const e = Math.max(0, 10 - inset),
    r = Math.max(0, 20 - inset);
  const at = (a: number, d: number) =>
    ({
      top: [inset + a, inset + d],
      bottom: [inset + a, H - inset - d],
      left: [inset + d, inset + a],
      right: [W - inset - d, inset + a],
    })[edge].join(" ");
  return (
    `M${at(0, 0)}Q${at(e, 0)} ${at(e, e)}L${at(e, depth - r)}Q${at(e, depth)} ${at(e + r, depth)}` +
    `L${at(length - e - r, depth)}Q${at(length - e, depth)} ${at(length - e, depth - r)}` +
    `L${at(length - e, e)}Q${at(length - e, 0)} ${at(length, 0)}${open ? "" : "Z"}`
  );
}

function MenuBar() {
  return (
    <div className="menubar" aria-hidden="true">
      <svg>
        <use href="#apple" />
      </svg>
      <b>Finder</b>
      <span>File</span>
      <span>Edit</span>
      <span>View</span>
      <span>Go</span>
      <span>Window</span>
      <svg className="battery" viewBox="0 0 26 12">
        <rect x="1" y="1" width="21" height="10" rx="2" stroke="currentColor" fill="none" />
        <rect x="3" y="3" width="16" height="6" rx="1" />
        <path d="M24 4q3 2 0 4Z" />
      </svg>
      <svg viewBox="0 0 20 16">
        <path d="M0 5Q10-4 20 5L18 7Q10 0 2 7ZM4 9Q10 3 16 9L14 11Q10 7 6 11ZM7 13Q10 10 13 13L10 16Z" />
      </svg>
      <svg viewBox="0 0 18 18" fill="none" stroke="currentColor" strokeWidth="2">
        <circle cx="7" cy="7" r="5.4" />
        <path d="m11 11 5 5" />
      </svg>
      <svg viewBox="0 0 18 18">
        <rect y="1" width="18" height="7" rx="3.5" />
        <rect y="10" width="18" height="7" rx="3.5" />
        <g fill="#fff2d5">
          <circle cx="4" cy="4.5" r="2.4" />
          <circle cx="14" cy="13.5" r="2.4" />
        </g>
      </svg>
      <time>Mon 9:41 AM</time>
    </div>
  );
}

export function TimerDemo() {
  const { time, focus, running, progress, completed, toggle, reset, skip } = useTimer();
  const [edge, setEdge] = useState<Edge>("top");
  const [hint, setHint] = useState(true);
  const [hover, setHover] = useState(false);
  const [keyboard, setKeyboard] = useState(false);
  const [folded, setFolded] = useState(false);

  // biome-ignore lint/correctness/useExhaustiveDependencies: moving to a new edge restarts the fold timer.
  useEffect(() => {
    setFolded(false);
    if (!running || hover || keyboard) return;
    const timeout = setTimeout(() => setFolded(true), 5000);
    return () => clearTimeout(timeout);
  }, [running, hover, keyboard, edge]);

  function play() {
    setHint(false);
    toggle();
  }

  const side = vertical(edge);
  const classes = ["slab", side && "v", !focus && "break", running && "running", folded && "folded"];
  const label = `${focus ? "Focus" : "Break"}, ${time} remaining, ${running ? "running" : "paused"}`;

  return (
    <figure aria-label="Interactive Still demo">
      <div className="frame">
        <div className="display">
          <MenuBar />
          <div
            id="timer"
            className={classes.filter(Boolean).join(" ")}
            data-edge={edge}
            onPointerEnter={() => setHover(true)}
            onPointerLeave={() => setHover(false)}
            style={{ "--left": progress } as CSSProperties}
          >
            <div className="surface" style={{ clipPath: `path("${shape(edge)}")` }}>
              <div className="lip">
                <i />
              </div>
            </div>
            <div className="body">
              <div className="emblem" aria-hidden="true">
                <div className="glow"></div>
                <svg viewBox="0 0 30 30">
                  <circle
                    cx="15"
                    cy="15"
                    r="14"
                    fill="none"
                    stroke="var(--accent)"
                    strokeOpacity=".16"
                    strokeWidth="2"
                  />
                  <circle
                    className="ring"
                    strokeDasharray={`${progress} 1`}
                    cx="15"
                    cy="15"
                    r="14"
                    fill="none"
                    stroke="var(--accent)"
                    strokeWidth="2"
                    strokeLinecap="round"
                    pathLength="1"
                    transform="rotate(-90 15 15)"
                  />
                  {focus ? (
                    <circle cx="15" cy="15" r="3.5" fill="var(--accent)" />
                  ) : (
                    <circle cx="15" cy="15" r="4.5" fill="none" stroke="var(--accent)" strokeWidth="1.5" />
                  )}
                </svg>
              </div>
              <div role="timer" aria-label={label} className={side ? "vtime" : "time"}>
                {side ? (
                  <>
                    <span>{time.slice(0, 2)}</span>
                    <i />
                    <span>{time.slice(3)}</span>
                  </>
                ) : (
                  <>
                    <span className="digits">{time}</span>
                    <span className="phase">{focus ? "FOCUS" : "BREATHE"}</span>
                  </>
                )}
              </div>
              {side && (
                <div className="sessions" aria-hidden="true">
                  {[0, 1, 2, 3].map((i) => (
                    <i key={i} className={i < completed % 4 ? "on" : ""} />
                  ))}
                </div>
              )}
              <span className="spacer" />
              <button
                className="play"
                onClick={play}
                aria-label={running ? "Pause timer" : "Start timer"}
                onFocus={(event) => setKeyboard(event.currentTarget.matches(":focus-visible"))}
                onBlur={() => setKeyboard(false)}
              >
                <svg viewBox="0 0 10 10" aria-hidden="true" fill="currentColor">
                  {running ? (
                    <>
                      <rect x="1.5" y="1" width="2.6" height="8" rx=".6" />
                      <rect x="5.9" y="1" width="2.6" height="8" rx=".6" />
                    </>
                  ) : (
                    <path d="M2.6 1L9.6 5L2.6 9Z" />
                  )}
                </svg>
              </button>
            </div>
            <svg className="outline" viewBox={side ? "0 0 64 224" : "0 0 248 52"} aria-hidden="true">
              <path d={shape(edge, 0.5, true)} />
            </svg>
          </div>
          {hint && (
            <button className="hint" onClick={play} aria-label="Try the timer">
              <svg viewBox="0 0 79 42" aria-hidden="true">
                <path
                  d="M76 35Q26 46 5 5M4 19 4 4 20 10"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.2"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </svg>
              Try it!
            </button>
          )}
        </div>
      </div>
      <figcaption>
        <div id="edges" role="group" aria-label="Timer position">
          <span>Choose an edge</span>
          {edges.map((position) => {
            const name = position[0].toUpperCase() + position.slice(1);
            return (
              <button
                key={position}
                data-edge={position}
                title={name}
                aria-label={name}
                aria-pressed={edge === position}
                onClick={() => {
                  setHint(false);
                  setEdge(position);
                }}
              >
                <svg aria-hidden="true">
                  <use href="#edge" />
                </svg>
              </button>
            );
          })}
        </div>
        <div>
          <button id="reset" onClick={reset}>
            Reset
          </button>
          <button id="skip" onClick={skip}>
            Skip to {focus ? "break" : "focus"}
          </button>
        </div>
      </figcaption>
    </figure>
  );
}
