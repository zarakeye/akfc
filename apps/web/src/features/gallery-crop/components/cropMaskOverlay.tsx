'use client';

import type { CropGrid, Shape } from '#features/gallery-crop/types/cropper.types.ts';
import { useId } from 'react';
import { JSX } from 'react/jsx-runtime';

type Props = {
  grid: CropGrid;
  shape?: Shape;
};

/**
 * A component that renders a crop mask overlay on top of an image.
 * The mask darkens the area outside the crop grid, allowing the user to focus on the selected area.
 *
 * @param {Props} props - The props for the CropMaskOverlay component.
 * @param {CropGrid} props.grid - The current state of the crop grid (position and size).
 * @param {Shape} [props.shape='rect'] - The shape of the crop grid ('rect' or 'circle').
 * @returns {JSX.Element} The rendered CropMaskOverlay component.
 */
export default function CropMaskOverlay({ grid, shape = 'rect' }: Props): JSX.Element {
  const maskId = useId(); // Unique ID for the mask to avoid conflicts if multiple instances are rendered
  return (
    <svg className="absolute inset-0 pointer-events-none" width="100%" height="100%">
      <defs>
        <mask id={maskId}>
          <rect x="0" y="0" width="100%" height="100%" fill="white" />
          {shape === 'circle' ? (
            <circle
              cx={grid.x + grid.width / 2}
              cy={grid.y + grid.height / 2}
              r={Math.min(grid.width, grid.height) / 2}
              fill="black"
            />
          ) : (
            <rect x={grid.x} y={grid.y} width={grid.width} height={grid.height} fill="black" />
          )}
        </mask>
      </defs>
      <rect x="0" y="0" width="100%" height="100%" fill="rgba(0,0,0,0.6)" mask={`url(#${maskId})`} />
    </svg>
  );
}
