'use client';

import { useRef, useState } from 'react';

/**
 * Options for the useTransformWithUndo hook.
 * @typedef {Object} UseTransformWithUndoOptions
 * @property {number} [commitDelay=300] - The delay in milliseconds before committing a transformation to history.
 */
type UseTransformWithUndoOptions = {
  commitDelay?: number; // ms
};

/**
 * A hook that manages a value with undo functionality.
 * It allows you to start an interaction, update the value, and end the interaction.
 * If the interaction lasts longer than the specified commit delay, the previous value is saved in history.
 * You can undo the last transformation or reset to the initial value.
 *
 * @template T - The type of the value being managed.
 * @param {T} initialValue - The initial value to manage.
 * @param {UseTransformWithUndoOptions} [options] - Optional configuration for the hook.
 * @returns {UseTransformWithUndoReturn<T>} An object containing the current value, functions to set, undo, reset, start and end interactions.
 */
type UseTransformWithUndoReturn<T> = {
  value: T;
  set: (nextValue: T) => void;
  undo: () => void;
  reset: () => void;
  startInteraction: () => void;
  endInteraction: () => void;
};

/**
 * A hook that manages a value with undo functionality.
 * It allows you to start an interaction, update the value, and end the interaction.
 * If the interaction lasts longer than the specified commit delay, the previous value is saved in history.
 * You can undo the last transformation or reset to the initial value.
 *
 * @template T - The type of the value being managed.
 * @param {T} initialValue - The initial value to manage.
 * @param {UseTransformWithUndoOptions} [options] - Optional configuration for the hook.
 * @returns {UseTransformWithUndoReturn<T>} An object containing the current value, functions to set, undo, reset, start and end interactions.
 */
export function useTransformWithUndo<T>(
  initialValue: T,
  options: UseTransformWithUndoOptions = {}
): UseTransformWithUndoReturn<T> {
  const { commitDelay = 300 } = options;

  const [value, setValue] = useState<T>(initialValue);
  const [, setHistory] = useState<T[]>([]);

  const interactionStartRef = useRef<T | null>(null);
  const interactionStartTimeRef = useRef<number | null>(null);

  /** ⚡ Appelé au début d’un geste (pointerdown : souris, doigt ou stylet) */
  const startInteraction = () => {
    if (interactionStartRef.current === null) {
      interactionStartRef.current = value;
      interactionStartTimeRef.current = Date.now();
    }
  };

  /** ⚡ Appelé à chaque changement */
  const update = (nextValue: T) => {
    setValue(nextValue);
  };

  /** ⚡ Appelé à la fin d’un geste (pointerup) */
  const endInteraction = () => {
    const startValue = interactionStartRef.current;
    const startTime = interactionStartTimeRef.current;

    if (startValue !== null && startTime !== null) {
      const duration = Date.now() - startTime;

      if (duration >= commitDelay) {
        setHistory((h) => [...h, startValue]);
      }
    }

    interactionStartRef.current = null;
    interactionStartTimeRef.current = null;
  };

  /**
   * Undoes the last transformation.
   * If there is no transformation to undo, it does nothing.
   * @returns {void}
   */
  const undo = () => {
    setHistory((h) => {
      const last = h[h.length - 1];
      if (last !== undefined) {
        setValue(last);
        return h.slice(0, -1);
      }
      return h;
    });
  };

  const reset = () => {
    setValue(initialValue);
    setHistory([]);
    interactionStartRef.current = null;
    interactionStartTimeRef.current = null;
  };

  return {
    value,
    set: update,
    undo,
    reset,
    startInteraction,
    endInteraction,
  };
}