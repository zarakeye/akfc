"use client";

import { JSX, useEffect, useRef, useState } from "react";
import { Circle, Square, Sun, Moon, Undo2, RotateCcw } from "lucide-react";
import type {
  CropperProps,
  CropGrid,
} from "#features/gallery-crop/types/cropper.types.ts";
import CropGridOverlay from "#features/gallery-crop/components/cropGridOverlay.tsx";
import CropMaskOverlay from "#features/gallery-crop/components/cropMaskOverlay.tsx";
import { useTransformWithUndo } from "#features/gallery-crop/hooks/useTransformWithUndo.ts";
import { MAX_OUTPUT_SIDE, outputSide, PHOTO_OUTPUT_TYPES, renameForType } from "#features/gallery-crop/lib/cropOutput.ts";
import { encodeCanvas } from "#features/gallery-crop/lib/encodeCanvas.ts";

const DEFAULT_WORKSPACE_WIDTH = 500; // px : taille de l'établi (carré) pour le calcul du cadre initial, avant que le ResizeObserver ne mesure la largeur réelle.
const WIDE_PANEL_MIN_WIDTH = 620; // px : au-delà → curseurs verticaux à droite
const ZOOM_RANGE = { min: 0.1, max: 3, step: 0.01 }; // curseur zoom : 10 % → 300 %
const ROTATION_RANGE = { min: -180, max: 180, step: 1 }; // curseur rotation : -180° → +180° (par pas de 1°)

type SliderControl = ReturnType<typeof useTransformWithUndo<number>>; /** Valeur + Undo + Reset. */

/**
 * Draws the cropped image onto the provided canvas based on the specified crop grid, zoom, rotation, and workspace size.
 * @param {HTMLCanvasElement} canvas - The canvas element to draw on. L'élément canvas sur lequel dessiner le crop.
 * @param {HTMLImageElement} img - The image element to crop. L'image source à recadrer.
 * @param {CropGrid} grid - The crop grid state (position and size). L'état de la grille de crop (position et taille).
 * @param {number} zoom - The zoom level. Le niveau de zoom.
 */ 
function drawCrop(
  canvas: HTMLCanvasElement,
  img: HTMLImageElement,
  grid: CropGrid,
  zoom: number,
  rotationDeg: number,
  workspaceWidth: number,
  outputSize: number,
  /** Fond opaque (pour un format sans transparence, JPEG) ; sans lui, les marges restent transparentes. */
  background?: string,
): void {
  const ctx = canvas.getContext("2d");
  if (!ctx) return;
  const containScale = Math.min(workspaceWidth / img.width, workspaceWidth / img.height);
  const drawnWidth = img.width * containScale;
  const drawnHeight = img.height * containScale;
  const imgLeft = (workspaceWidth - drawnWidth) / 2;
  const imgTop = (workspaceWidth - drawnHeight) / 2;
  const outputScale = outputSize / Math.max(grid.width, grid.height);
  const outputWidth = Math.max(1, Math.round(grid.width * outputScale));
  const outputHeight = Math.max(1, Math.round(grid.height * outputScale));
  // Changer la taille d'un canvas l'efface et remet ses transformations à zéro.
  canvas.width = outputWidth;
  canvas.height = outputHeight;
  // Superflu en théorie, mais sans lui Chrome ne lisse pas pareil une image retournée à 180°.
  ctx.clearRect(0, 0, outputWidth, outputHeight);
  if (background) {
    ctx.fillStyle = background;
    ctx.fillRect(0, 0, outputWidth, outputHeight);
  }
  ctx.scale(outputScale, outputScale);
  ctx.translate(-grid.x, -grid.y);
  const centerX = workspaceWidth / 2;
  const centerY = workspaceWidth / 2;
  ctx.translate(centerX, centerY);
  ctx.scale(zoom, zoom);
  ctx.rotate((rotationDeg * Math.PI) / 180);
  ctx.translate(-centerX, -centerY);
  ctx.drawImage(img, imgLeft, imgTop, drawnWidth, drawnHeight);
}

/**
 * Measures the width of the workspace element.
 * @param {HTMLDivElement | null} workspace - The workspace element to measure.
 * @returns {number} The width of the workspace element, or a default value if the element is null.
 */
function measureWorkspace(workspace: HTMLDivElement | null): number {
  return workspace?.getBoundingClientRect().width || DEFAULT_WORKSPACE_WIDTH;
}

interface SliderFieldProps {
  label: string;
  control: SliderControl;
  min: number;
  max: number;
  step: number;
  decimals: number;
  unit?: string;
  vertical: boolean;
}

/** Curseur + champ éditable + Undo + Reset (avatar). Vertical ou horizontal.
 *
 * @param label - Le libellé du curseur.
 * @param control - Le contrôleur de valeur (zoom ou rotation).
 * @param min - La valeur minimale.
 * @param max - La valeur maximale.
 * @param step - Le pas de variation.
 * @param decimals - Le nombre de décimales à afficher.
 * @param unit - L'unité de mesure.
 * @param vertical - Indique si le curseur est vertical.
 * 
 * @returns {JSX.Element} Le composant SliderField.
 */
function SliderField({
  label, control, min, max, step, decimals, unit, vertical,
}: SliderFieldProps): JSX.Element {
  // Le champ affiche la valeur du curseur, sauf pendant la saisie : `draft` garde alors le texte
  // tapé. Pas d'effet qui recopie la valeur dans un état (règle react-hooks/set-state-in-effect) :
  // l'affichage se DÉDUIT de `draft ?? valeur`, et valider ou annuler la saisie remet `draft` à null.
  const [draft, setDraft] = useState<string | null>(null);
  const text = draft ?? (decimals ? control.value.toFixed(decimals) : String(Math.round(control.value)));
  const commitText = (typedText: string) => {
    const typedValue = Number(typedText);
    if (!Number.isNaN(typedValue)) control.set(Math.min(max, Math.max(min, typedValue)));
    setDraft(null);
  };
  const range = (
    <input
      type="range" min={min} max={max} step={step} value={control.value}
      onPointerDown={control.startInteraction}
      onPointerUp={control.endInteraction}
      onChange={(e) => control.set(Number(e.target.value))}
      aria-label={label}
      className={vertical ? "h-36" : "w-40"}
      style={vertical
        ? { writingMode: "vertical-lr", direction: "rtl", accentColor: "#059669", cursor: "pointer" }
        : { accentColor: "#059669", cursor: "pointer" }}
    />
  );

  // Le champ éditable est un `<input type="number">` pour la saisie au clavier, avec un bouton Undo et un bouton Reset.
  const field = (
    <div className="flex items-center gap-1">
      <input
        type="number" value={text} min={min} max={max} step={step}
        onChange={(e) => setDraft(e.target.value)}
        onBlur={(e) => commitText(e.target.value)}
        onKeyDown={(e) => { if (e.key === "Enter") commitText((e.target as HTMLInputElement).value); }}
        className="w-16 rounded-md border px-1.5 py-1 text-center text-xs outline-none border-border bg-card text-foreground focus:border-brand"
      />
      {unit && <span className="text-xs text-muted-foreground">{unit}</span>}
    </div>
  );

  const actions = (
    <div className="flex gap-1">
      <button type="button" onClick={control.undo} title="Défaire" className="inline-flex items-center rounded-md px-2 py-1 text-xs transition-colors text-muted-foreground hover:bg-muted">
        <Undo2 className="h-3.5 w-3.5" />
      </button>
      <button type="button" onClick={control.reset} title="Réinitialiser" className="inline-flex items-center rounded-md px-2 py-1 text-xs transition-colors text-muted-foreground hover:bg-muted">
        <RotateCcw className="h-3.5 w-3.5" />
      </button>
    </div>
  );

  if (vertical) {
    return (
      <div className="flex flex-col items-center gap-2">
        <span className="text-[11px] font-medium uppercase tracking-wide text-muted-foreground">{label}</span>
        {range}{field}{actions}
      </div>
    );
  }
  return (
    <div className="flex items-center gap-2">
      <span className="w-16 shrink-0 text-xs font-medium text-muted-foreground">{label}</span>
      {range}{field}{actions}
    </div>
  );
}

/**
 * The Cropper component provides an interface for cropping images with zoom and rotation controls.
 * It allows users to select a crop area, adjust zoom and rotation, and preview the cropped image.
 * 
 * @param {CropperProps} props - The props for the Cropper component.
 * @returns {JSX.Element} The rendered Cropper component.
 */
export default function Cropper({
  picture,
  onCrop,
  onCancel,
  defaultTheme = "dark",
  controls = "horizontal",
  shape = "rect",
  onShapeChange,
  initialTransform,
  outputTypes = PHOTO_OUTPUT_TYPES,
  maxOutputSide = MAX_OUTPUT_SIDE,
}: CropperProps): JSX.Element {
  const [theme, setTheme] = useState(defaultTheme);
  const dark = theme === "dark";
  const responsive = controls === "responsive";

  const previewCanvasRef = useRef<HTMLCanvasElement | null>(null);
  const workspaceRef = useRef<HTMLDivElement | null>(null);
  const panelRef = useRef<HTMLDivElement | null>(null);
  const imgRef = useRef<HTMLImageElement | null>(null);
  const lastWorkspaceWidth = useRef(0);

  const zoom = useTransformWithUndo(initialTransform?.zoom ?? 1, { commitDelay: 250 });
  const rotation = useTransformWithUndo(initialTransform?.rotation ?? 0, { commitDelay: 250 });

  const [grid, setGrid] = useState<CropGrid>({ x: 150, y: 150, width: 200, height: 200 });
  const [isWidePanel, setIsWidePanel] = useState(true);

  // Responsive : largeur dispo du panneau.
  useEffect(() => {
    if (!responsive) return;
    const panel = panelRef.current;
    if (!panel) return;
    const resizeObserver = new ResizeObserver((entries) => {
      setIsWidePanel(entries[0].contentRect.width >= WIDE_PANEL_MIN_WIDTH);
    });
    resizeObserver.observe(panel);
    return () => resizeObserver.disconnect();
  }, [responsive]);

  // Le ResizeObserver mesure la largeur de l'établi (workspace) et calcule le cadre initial en proportion.
  // Ensuite, il suit (fitGridToWorkspace) les changements de largeur et adapte le cadre en proportion.
  useEffect(() => {
    const workspace = workspaceRef.current;
    if (!workspace) return;

    const placeInitialGrid = (workspaceWidth: number) => {
      if (!workspaceWidth) return;
      lastWorkspaceWidth.current = workspaceWidth;
      if (initialTransform) {
        const gridFrac = initialTransform.gridFrac;
        setGrid({ x: gridFrac.x * workspaceWidth, y: gridFrac.y * workspaceWidth, width: gridFrac.width * workspaceWidth, height: gridFrac.height * workspaceWidth });
      } else {
        // Un carré centré, en proportion de l'établi : 60 % pour l'avatar, 40 % pour la
        // galerie (200 px sur l'établi de 500 px, comme l'ancien cadre fixe). En pixels
        // fixes, le cadre de la galerie n'était centré que sur un établi de 500 px.
        const gridSide = workspaceWidth * (responsive ? 0.6 : 0.4);
        const margin = (workspaceWidth - gridSide) / 2;
        setGrid({ x: margin, y: margin, width: gridSide, height: gridSide });
      }
    };
    const fitGridToWorkspace = () => {
      const workspaceWidth = workspace.getBoundingClientRect().width;
      if (!lastWorkspaceWidth.current) return placeInitialGrid(workspaceWidth);
      if (!workspaceWidth || workspaceWidth === lastWorkspaceWidth.current) return;
      const ratio = workspaceWidth / lastWorkspaceWidth.current;
      lastWorkspaceWidth.current = workspaceWidth;
      setGrid((previousGrid) => ({ x: previousGrid.x * ratio, y: previousGrid.y * ratio, width: previousGrid.width * ratio, height: previousGrid.height * ratio }));
    };
    fitGridToWorkspace();
    const resizeObserver = new ResizeObserver(fitGridToWorkspace);
    resizeObserver.observe(workspace);
    return () => resizeObserver.disconnect();
  }, [initialTransform, responsive]);

  // Quand la photo change, on recharge l'image et on redessine l'aperçu.
  // Le redessin de l'aperçu est déclenché par le changement de `imgVersion` (incrémenté à chaque chargement).
  // Le redessin est aussi déclenché par le changement de la grille, du zoom ou de la rotation.
  // Le redessin de l'aperçu est fait à la résolution de l'image, pas à celle de l'écran.
  // Le redessin de l'aperçu est fait dans un canvas, pour que le navigateur ne fasse pas de lissage sur l'image affichée.
  const [imgVersion, setImgVersion] = useState(0);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [encoding, setEncoding] = useState(false);
  useEffect(() => {
    const img = new Image();
    img.src = picture.previewUrl;
    img.onload = () => {
      imgRef.current = img;
      setImgVersion((previousVersion) => previousVersion + 1);
    };
    // Un fichier que le navigateur ne sait pas décoder : on le dit, au lieu d'un aperçu vide
    // et d'un bouton « Recadrer » qui ne fait rien.
    img.onerror = () => setErrorMessage("Le navigateur ne sait pas lire cette image : elle ne peut pas être recadrée.");
  }, [picture.previewUrl]);

  // Aperçu redessiné quand la grille, le zoom, la rotation ou l'image changent. Les valeurs sont
  // lues dans des constantes : le React Compiler mémoïse lui-même, sans useCallback à maintenir.
  const zoomValue = zoom.value;
  const rotationValue = rotation.value;
  useEffect(() => {
    const canvas = previewCanvasRef.current;
    const img = imgRef.current;
    if (!canvas || !img) return;
    drawCrop(canvas, img, grid, zoomValue, rotationValue, measureWorkspace(workspaceRef.current), 120);
  }, [grid, zoomValue, rotationValue, imgVersion]);

  const handleCrop = async () => {
    const img = imgRef.current;
    if (!img || encoding) return; // un second clic pendant l'encodage ne produit pas un second fichier
    const workspaceWidth = measureWorkspace(workspaceRef.current);
    // À la résolution de la photo, pas à celle de l'écran (plafonnée par maxOutputSide).
    const outputSize = outputSide({
      gridWidth: grid.width, gridHeight: grid.height,
      imageWidth: img.naturalWidth, imageHeight: img.naturalHeight,
      workspaceWidth, zoom: zoom.value, maxSide: maxOutputSide,
    });
    // Un format sans transparence peut être le dernier recours : on peint alors un fond blanc, pour
    // que les marges (image dézoomée ou tournée) aient la même couleur quel que soit le format obtenu.
    const opaque = outputTypes.includes("image/jpeg");
    const canvas = document.createElement("canvas");
    drawCrop(canvas, img, grid, zoom.value, rotation.value, workspaceWidth, outputSize, opaque ? "#ffffff" : undefined);
    setErrorMessage(null);
    setEncoding(true);
    const blob = await encodeCanvas(canvas, outputTypes).finally(() => setEncoding(false));
    // Aucun format n'a pu être écrit (mémoire du navigateur épuisée par une photo immense, par
    // exemple) : on le dit, au lieu d'un bouton qui ne fait rien.
    if (!blob) return setErrorMessage("L'image recadrée n'a pas pu être produite. Réessayez avec un cadre plus petit ou une photo plus légère.");
    const gridFrac = {
      x: grid.x / workspaceWidth, y: grid.y / workspaceWidth, width: grid.width / workspaceWidth, height: grid.height / workspaceWidth,
    };
    onCrop({
      pictureId: picture.id,
      // Le nom suit le format obtenu : le serveur exige que l'extension et le type concordent.
      croppedFile: new File([blob], renameForType(picture.file.name, blob.type), {
        type: blob.type,
        lastModified: Date.now(),
      }),
      recipe: { zoom: zoom.value, rotation: rotation.value, gridFrac, shape },
    });
  };

  const resetAll = () => {
    zoom.reset();
    rotation.reset();
  };

  const rounded = shape === "circle" ? "rounded-full" : "";

  const toolbarButtonClass = (active: boolean) =>
    `inline-flex h-9 w-9 items-center justify-center rounded-lg border transition-colors ${
      active
        ? "border-brand bg-brand/15 text-success"
        : "border-border text-muted-foreground hover:bg-muted"
    }`;

  const preview = (
    <div className="flex flex-col items-center gap-2">
      {responsive && <span className="text-[11px] uppercase tracking-wide text-muted-foreground">Aperçu</span>}
      <canvas
        ref={previewCanvasRef}
        className={`object-contain border ${responsive ? `h-28 w-28 border-border bg-card overflow-hidden ${rounded}` : "h-32 w-32"}`}
      />
    </div>
  );

  return (
    <div className="fixed inset-0 bg-black/70 flex items-start justify-center z-50 p-4 overflow-auto">
      <div ref={panelRef} className={`${theme} bg-card text-foreground p-4 rounded shadow w-full sm:w-auto max-w-full max-h-[92dvh] overflow-auto`}>
        {/* Barre d'outils : formes (avatar) et thème */}
        <div className="mb-3 flex items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            {onShapeChange && (
              <>
                <span className="mr-1 text-[11px] uppercase tracking-wide text-muted-foreground">Forme</span>
                <button type="button" onClick={() => onShapeChange("circle")} className={toolbarButtonClass(shape === "circle")} aria-label="Cercle" aria-pressed={shape === "circle"}><Circle className="h-5 w-5" /></button>
                <button type="button" onClick={() => onShapeChange("rect")} className={toolbarButtonClass(shape === "rect")} aria-label="Carré" aria-pressed={shape === "rect"} data-tour="cropper.square"><Square className="h-5 w-5" /></button>
              </>
            )}
          </div>
          <button type="button" onClick={() => setTheme(dark ? "light" : "dark")} className={toolbarButtonClass(false)} title={dark ? "Thème clair" : "Thème sombre"} aria-label="Basculer le thème">
            {dark ? <Sun className="h-5 w-5" /> : <Moon className="h-5 w-5" />}
          </button>
        </div>

        {/* Établi + (responsive : curseurs + aperçu) */}
        <div className={`flex gap-4 ${responsive && isWidePanel ? "flex-row items-start" : "flex-col items-center sm:items-start"} ${responsive && !isWidePanel ? "sm:flex-col" : "sm:flex-row"}`}>
          <div
            ref={workspaceRef}
            className="relative w-full max-w-125 aspect-square overflow-hidden bg-checkerboard"
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src={picture.previewUrl}
              alt=""
              className="absolute w-full h-full object-contain pointer-events-none"
              style={{ transform: `scale(${zoom.value}) rotate(${rotation.value}deg)` }}
            />
            <CropMaskOverlay grid={grid} shape={shape} />
            <CropGridOverlay grid={grid} setGrid={setGrid} workspaceRef={workspaceRef} shape={shape} />
          </div>

          {responsive ? (
            isWidePanel ? (
              <div className="flex flex-row items-start gap-5">
                <div className="flex gap-4">
                  <SliderField label="Zoom" control={zoom} min={ZOOM_RANGE.min} max={ZOOM_RANGE.max} step={ZOOM_RANGE.step} decimals={2} vertical />
                  <SliderField label="Rotation" control={rotation} min={ROTATION_RANGE.min} max={ROTATION_RANGE.max} step={ROTATION_RANGE.step} decimals={0} unit="°" vertical />
                </div>
                {preview}
              </div>
            ) : (
              <div className="flex flex-col items-center gap-4">
                {preview}
                <div className="flex flex-col gap-3">
                  <SliderField label="Zoom" control={zoom} min={ZOOM_RANGE.min} max={ZOOM_RANGE.max} step={ZOOM_RANGE.step} decimals={2} vertical={false} />
                  <SliderField label="Rotation" control={rotation} min={ROTATION_RANGE.min} max={ROTATION_RANGE.max} step={ROTATION_RANGE.step} decimals={0} unit="°" vertical={false} />
                </div>
              </div>
            )
          ) : (
            preview
          )}
        </div>

        {/* Curseurs GALERIE (horizontal) */}
        {!responsive && (
          <div className="flex flex-wrap gap-4 mt-4">
            <div className="flex items-center gap-2">
              <span className="w-14 shrink-0 text-xs font-medium text-muted-foreground">Zoom</span>
              <input type="range" min={ZOOM_RANGE.min} max={ZOOM_RANGE.max} step={ZOOM_RANGE.step} value={zoom.value}
                aria-label="Zoom"
                onPointerDown={zoom.startInteraction} onPointerUp={zoom.endInteraction}
                onChange={(e) => zoom.set(Number(e.target.value))}
                className="h-1.5 w-36 cursor-pointer accent-emerald-600" />
              <button type="button" onClick={zoom.undo} className="rounded-md px-2 py-1 text-xs text-muted-foreground transition-colors hover:bg-muted">Défaire</button>
              <button type="button" onClick={zoom.reset} className="rounded-md px-2 py-1 text-xs text-muted-foreground transition-colors hover:bg-muted">Réinit.</button>
            </div>
            <div className="flex items-center gap-2">
              <span className="w-14 shrink-0 text-xs font-medium text-muted-foreground">Rotation</span>
              <input type="range" min={ROTATION_RANGE.min} max={ROTATION_RANGE.max} step={ROTATION_RANGE.step} value={rotation.value}
                aria-label="Rotation"
                onPointerDown={rotation.startInteraction} onPointerUp={rotation.endInteraction}
                onChange={(e) => rotation.set(Number(e.target.value))}
                className="h-1.5 w-36 cursor-pointer accent-emerald-600" />
              <button type="button" onClick={rotation.undo} className="rounded-md px-2 py-1 text-xs text-muted-foreground transition-colors hover:bg-muted">Défaire</button>
              <button type="button" onClick={rotation.reset} className="rounded-md px-2 py-1 text-xs text-muted-foreground transition-colors hover:bg-muted">Réinit.</button>
            </div>
            <button type="button" onClick={resetAll} className="rounded-full px-3 py-1.5 text-sm font-medium text-destructive transition-colors hover:bg-destructive-muted">Tout réinitialiser</button>
          </div>
        )}

        <div className="flex justify-end gap-2 mt-4">
          {errorMessage && <p role="alert" className="mr-auto self-center text-sm text-destructive">{errorMessage}</p>}
          <button type="button" onClick={onCancel} className="rounded-full px-4 py-2 text-sm font-medium text-foreground transition-colors hover:bg-muted">Annuler</button>
          <button type="button" onClick={() => void handleCrop()} disabled={encoding} data-tour="cropper.crop" className="rounded-full bg-brand px-4 py-2 text-sm font-medium text-brand-foreground transition-colors hover:bg-brand/90 disabled:opacity-60">{encoding ? "Recadrage…" : "Recadrer"}</button>
        </div>
      </div>
    </div>
  );
}
