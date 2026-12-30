// Garde : aucun NOUVEAU composant ignoré par le React Compiler.
//
// Le Compiler saute sans un mot un composant qu'il ne sait pas lire (un `try … finally`, une
// condition dans un `try`, un eslint-disable sur une règle de React) : le site marche, mais ce
// composant refait tout à chaque rendu. Cette garde le lance comme le fait `next build`, et compare
// ce qu'il ignore à la liste ci-dessous, où chaque exception a sa raison.
//
// Elle échoue aussi quand une exception ne sert plus : la liste ne peut que dire vrai.
// Un composant qui commence par "use no memo" a déjà dit son choix : il n'a pas à y figurer.
import fs from "node:fs";
import { createRequire } from "node:module";
import { availableParallelism } from "node:os";
import { isMainThread, parentPort, Worker, workerData } from "node:worker_threads";

const SRC = "apps/web/src";

/** Les exceptions : « fichier › fonction », rangées par raison. */
const ACCEPTED = {
  "Ce hook ou ce composant attend une réponse (try … finally) et ne calcule rien de coûteux": [
    "app/(admin)/dashboard/events/[id]/edit/page.tsx › EditEventPage",
    "app/(admin)/dashboard/seminars/[id]/edit/page.tsx › EditStagePage",
    "app/(admin)/dashboard/users/[id]/edit/page.tsx › EditUserPage",
    "app/(public)/mes-espaces/page.tsx › MemberDepositBar",
    "features/admin/common/components/SessionsManager.tsx › SessionForm",
    "features/admin/common/components/SessionsManager.tsx › SessionsManager",
    "features/admin/disciplines/forms/DisciplineForm.tsx › DisciplineForm",
    "features/admin/library/forms/DragNDropForm.tsx › DragNDropForm",
    "features/avatar/CameraCapture.tsx › CameraCapture",
    "features/finder-core/components/FinderBinRootView.tsx › FinderBinRootView",
    "features/finder-core/components/PreviewPanel.tsx › DocxPreview",
    "features/finder-core/components/RenameInput.tsx › RenameInput",
    "features/finder-core/hooks/useFinderData.ts › useFinderData",
    "features/finder-core/hooks/useFinderSearch.ts › useFinderSearch",
    "features/finder-core/hooks/useNodeMetadata.ts › useNodeMetadata",
    "features/finder-core/hooks/useNodeTextContent.ts › useNodeTextContent",
  ],
  "Un effet ne suit volontairement qu'une partie de ses dépendances (eslint-disable justifié sur place)": [
    "features/admin/galleries/forms/UpdateGalleryForm.tsx › UpdateGalleryForm",
    "features/finder-core/components/DescriptionField.tsx › DescriptionField",
    "features/member-documents/DocumentReaderPanel.tsx › DocumentReaderPanel",
    "features/page-builder/components/useResolvedPreviewMedia.ts › useResolvedPreviewMedia",
    "features/trash-view/components/SearchInput.tsx › SearchInput",
  ],
  "L'éditeur Tiptap et ce qui vient de son modèle : ils gèrent eux-mêmes leur mémoire": [
    "features/editor-tiptap/node/image-upload-node/image-upload-node.tsx › useFileUpload",
    "features/page-builder/blocks/tiptap/builder-tiptap-editor.tsx › BuilderTipTapEditor",
    "hooks/use-throttled-callback.ts › useThrottledCallback",
  ],
  "Autour de react-hook-form, que le Compiler suit mal": [
    "components/ui/FormRow.tsx › FormRow",
  ],
  "Une écriture que le Compiler ne connaît pas encore (un compteur dans une fonction interne)": [
    "features/docs/entities/SchemaDiagram.tsx › SchemaDiagram",
  ],
  "À alléger": [
    "features/gallery-crop/components/Cropper.tsx › Cropper",
  ],
};

// Babel est celui que Next.js embarque et utilise pour le Compiler : rien de plus à installer.
const require = createRequire(new URL("../apps/web/package.json", import.meta.url));
const babel = require("next/dist/compiled/babel/core");
const compiler = require("babel-plugin-react-compiler");

/** Le nom de la fonction qui commence à cette ligne. */
function nameAt(source, line) {
  const text = source.split("\n").slice(line - 1, line + 1).join(" ");
  return /(?:function\s*\*?|const|let)\s+(\w+)/.exec(text)?.[1] ?? "(sans nom)";
}

/** Ce que le Compiler ignore dans un fichier : Map « fichier › fonction » → { line, reason }. */
function skippedIn(file) {
  const source = fs.readFileSync(`${SRC}/${file}`, "utf8");
  const skipped = new Map();
  const logEvent = (_, event) => {
    if (event.kind === "CompileSuccess" || event.kind === "CompileSkip" || !event.fnLoc) return;
    const key = `${file} › ${nameAt(source, event.fnLoc.start.line)}`;
    if (skipped.has(key)) return;
    const detail = event.detail?.options ?? event.detail;
    skipped.set(key, {
      line: (event.detail?.primaryLocation?.() ?? detail?.loc ?? event.fnLoc).start.line,
      reason: (detail?.reason ?? event.kind).replace(/^\(BuildHIR::\w+\) /, ""),
    });
  };
  babel.transformSync(source, {
    filename: `${SRC}/${file}`,
    babelrc: false,
    configFile: false,
    code: false,
    parserOpts: { plugins: ["typescript", "jsx"] },
    plugins: [[compiler, { panicThreshold: "none", logger: { logEvent } }]],
  });
  return skipped;
}

/** Analyse les fichiers à plusieurs : un cœur seul y passe une vingtaine de secondes. */
async function skippedInAll(files) {
  const count = Math.min(availableParallelism(), 8);
  const parts = await Promise.all(
    Array.from({ length: count }, (_, i) => {
      const share = files.filter((_, n) => n % count === i);
      return new Promise((resolve, reject) => {
        const worker = new Worker(new URL(import.meta.url), { workerData: share });
        worker.once("message", resolve);
        worker.once("error", reject);
      });
    }),
  );
  return new Map(parts.flat().sort(([a], [b]) => a.localeCompare(b)));
}

async function main() {
  const files = fs
    .readdirSync(SRC, { recursive: true })
    .map((f) => f.replaceAll("\\", "/"))
    .filter((f) => /\.tsx?$/.test(f) && !/\.(test|d)\.tsx?$/.test(f));

  const skipped = await skippedInAll(files);
  const accepted = new Set(Object.values(ACCEPTED).flat());
  const fresh = [...skipped].filter(([key]) => !accepted.has(key));
  const stale = [...accepted].filter((key) => !skipped.has(key));

  if (fresh.length > 0) {
    console.error(`✗ React Compiler : ${fresh.length} composant(s) ou hook(s) ignoré(s), sans raison connue :`);
    for (const [key, { line, reason }] of fresh) console.error(`  - ${key}\n    ligne ${line} : ${reason}`);
    console.error("  Sortez le passage en cause dans une petite fonction (doc : chapitre « Next.js et next.config.ts »),");
    console.error("  ou ajoutez-le à ACCEPTED, dans scripts/check-react-compiler.mjs, sous sa raison.");
  }
  if (stale.length > 0) {
    console.error(`✗ React Compiler : ${stale.length} exception(s) qui ne servent plus. Retirez-les d'ACCEPTED,`);
    console.error("  dans scripts/check-react-compiler.mjs :");
    for (const key of stale) console.error(`  - ${key}`);
  }
  if (fresh.length > 0 || stale.length > 0) process.exit(1);
  console.log(`✓ React Compiler : rien de nouveau d'ignoré (${accepted.size} exceptions, chacune avec sa raison)`);
}

if (isMainThread) await main();
else parentPort.postMessage(workerData.flatMap((file) => [...skippedIn(file)]));
