import { useState, useEffect, useRef } from 'react';

/**
 * Smoothly animates a numeric KPI value toward `target` using cubic ease-out,
 * starting cleanly from 0 on first mount (without flashing target->0->target)
 * and interpolating seamlessly on live updates. Respects `prefers-reduced-motion`.
 */
export function useCountUp(target: number, durationMs = 680): number {
  const prefersReduced =
    typeof window !== 'undefined' &&
    window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

  const [value, setValue] = useState<number>(() => (prefersReduced ? target : 0));
  const currentRef = useRef<number>(prefersReduced ? target : 0);

  useEffect(() => {
    if (prefersReduced) {
      currentRef.current = target;
      setValue(target);
      return;
    }

    const from = currentRef.current;
    if (from === target) return;

    let rafId = 0;
    const start = performance.now();

    const tick = (now: number) => {
      const elapsed = now - start;
      const progress = Math.min(elapsed / durationMs, 1);
      const eased = 1 - Math.pow(1 - progress, 3);
      const next = Math.round(from + (target - from) * eased);
      currentRef.current = next;
      setValue(next);
      if (progress < 1) {
        rafId = requestAnimationFrame(tick);
      }
    };

    rafId = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(rafId);
  }, [target, durationMs, prefersReduced]);

  return value;
}
