import { useEffect, useState } from "react";

const durations = { focus: 25 * 60, short: 5 * 60, long: 15 * 60 };
type Phase = keyof typeof durations;
type Timer = {
  phase: Phase;
  completed: number;
  remaining: number;
  deadline: number | null;
};

function ready(phase: Phase, completed: number): Timer {
  return { phase, completed, remaining: durations[phase], deadline: null };
}

function advance({ phase, completed }: Timer, finished: boolean) {
  if (phase !== "focus") return ready("focus", completed);
  if (!finished) return ready("short", completed);
  const count = completed + 1;
  return ready(count % 4 === 0 ? "long" : "short", count);
}

function elapsed(timer: Timer, now: number) {
  if (timer.deadline === null) return timer;
  const remaining = (timer.deadline - now) / 1000;
  return remaining > 0 ? { ...timer, remaining } : advance(timer, true);
}

export function useTimer() {
  const [timer, setTimer] = useState(() => ready("focus", 0));
  const { phase, completed, deadline, remaining } = timer;

  useEffect(() => {
    if (deadline === null) return;
    const interval = setInterval(() => {
      const now = Date.now();
      setTimer((current) => elapsed(current, now));
    }, 1000);
    return () => clearInterval(interval);
  }, [deadline]);

  function toggle() {
    const now = Date.now();
    if (deadline === null) {
      setTimer({ ...timer, deadline: now + remaining * 1000 });
    } else {
      setTimer({ ...elapsed(timer, now), deadline: null });
    }
  }

  const seconds = Math.ceil(remaining);
  const time = [Math.floor(seconds / 60), seconds % 60].map((n) => String(n).padStart(2, "0")).join(":");

  return {
    time,
    completed,
    running: deadline !== null,
    focus: phase === "focus",
    progress: Math.max(remaining / durations[phase], 0.012),
    toggle,
    reset: () => setTimer(ready(phase, completed)),
    skip: () => setTimer(advance(timer, false)),
  };
}
