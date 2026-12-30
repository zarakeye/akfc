'use client';

import { JSX, useEffect, useRef } from 'react';
import type { CropGrid, Shape } from '#features/gallery-crop/types/cropper.types.ts';

type Props = {
  grid: CropGrid;
  setGrid: React.Dispatch<React.SetStateAction<CropGrid>>;
  workspaceRef: React.RefObject<HTMLDivElement | null>;
  shape?: Shape;
};

/**
 * A component that renders a crop grid overlay on top of an image.
 * The grid can be dragged around within the bounds of the workspace.
 *
 * @param {Props} props - The props for the CropGridOverlay component.
 * @param {CropGrid} props.grid - The current state of the crop grid (position and size).
 * @param {React.Dispatch<React.SetStateAction<CropGrid>>} props.setGrid - A function to update the crop grid state.
 * @param {React.RefObject<HTMLDivElement | null>} props.workspaceRef - A ref to the workspace element containing the image.
 * @param {Shape} [props.shape='rect'] - The shape of the crop grid ('rect' or 'circle').
 * @returns {JSX.Element} The rendered CropGridOverlay component.
 */
export default function CropGridOverlay({ grid, setGrid, workspaceRef, shape = 'rect' }: Props): JSX.Element {
  const gridRef = useRef<HTMLDivElement | null>(null);
  const dragStart = useRef<{ mouseX: number; mouseY: number; gridX: number; gridY: number } | null>(null);

  const onPointerDown = (e: React.PointerEvent) => {
    e.preventDefault();
    dragStart.current = { mouseX: e.clientX, mouseY: e.clientY, gridX: grid.x, gridY: grid.y };
  };

  useEffect(() => {
    const onPointerMove = (e: PointerEvent) => {
      const start = dragStart.current;
      const workspace = workspaceRef.current;
      if (!start || !workspace) return;
      const dx = e.clientX - start.mouseX;
      const dy = e.clientY - start.mouseY;
      const rect = workspace.getBoundingClientRect();
      setGrid((prev) => ({
        ...prev,
        x: Math.min(Math.max(start.gridX + dx, 0), rect.width - prev.width),
        y: Math.min(Math.max(start.gridY + dy, 0), rect.height - prev.height),
      }));
    };
    const onPointerUp = () => { dragStart.current = null; };
    window.addEventListener('pointermove', onPointerMove);
    window.addEventListener('pointerup', onPointerUp);
    // Geste interrompu par le système (appel, geste de navigation) : le cadre est lâché aussi.
    window.addEventListener('pointercancel', onPointerUp);
    return () => {
      window.removeEventListener('pointermove', onPointerMove);
      window.removeEventListener('pointerup', onPointerUp);
      window.removeEventListener('pointercancel', onPointerUp);
    };
  }, [setGrid, workspaceRef]);

  return (
    <div
      ref={gridRef}
      onPointerDown={onPointerDown}
      className="absolute border-2 border-white/90 pointer-events-auto cursor-move select-none touch-none overflow-hidden"
      style={{
        left: grid.x,
        top: grid.y,
        width: grid.width,
        height: grid.height,
        borderRadius: shape === 'circle' ? '9999px' : undefined,
      }}
    >
      <div className="w-full h-full grid grid-cols-3 grid-rows-3">
        {Array.from({ length: 9 }).map((_, i) => (
          <div key={i} className="border border-border/60" />
        ))}
      </div>
    </div>
  );
}
