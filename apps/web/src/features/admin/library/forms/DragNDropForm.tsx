'use client';

import { JSX, useState, useRef, useEffect } from 'react';
import { useDropzone, type Accept } from 'react-dropzone';
import { useForm, useWatch } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

import { trpc } from '#core/trpc/trpcClient.ts';
import { FormRow } from '#components/ui/FormRow.tsx';
import { useSessionStore } from '#lib/stores/useSessionStore.ts';
import { useFinderStore } from '#features/finder-core/state/useFinderStore.ts';
import { HEIC_ACCEPT, countHeic, heicFailureMessage, heicProgressMessage, toBrowserImages } from '#features/media/heic/browserImages.ts';

import type { PictureWithOriginal } from '#features/media/types/picture.types.ts';
import type { CropResult } from '#features/gallery-crop/types/cropper.types.ts';
import Cropper from '#features/gallery-crop/components/Cropper.tsx';
import { PdfThumbnail } from '#features/common-repository/PdfThumbnailClient.tsx';
import { uploadToR2 } from '#features/media/uploadToR2.ts';

/**
 * DragNDropForm — envoi de fichiers vers la bibliothèque AKFC (stockage R2).
 *
 * Accepte images, vidéos, audios, documents et archives. Chaque fichier est
 * envoyé directement au bucket (URL signée), puis enregistré côté serveur ;
 * les vignettes et affiches sont fabriquées par le serveur à l'affichage.
 *
 * ─── Fichier déjà présent ─────────────────────────────────────────────────
 *
 * Avant l'envoi, on demande au serveur quels noms existent déjà dans la
 * destination. Si c'est le cas, l'utilisateur choisit (dialogue) : Annuler
 * (ces fichiers sont ignorés) ou Remplacer. Jamais d'écrasement silencieux ; le contenu remplacé
 * est gardé dans les versions du fichier.
 *
 * ─── Le formulaire ────────────────────────────────────────────────────────
 *
 * Pas de server action ici : les fichiers partent du navigateur vers le
 * bucket, puis sont enregistrés par des mutations tRPC. React Hook Form garde
 * la destination et la valide (`formSchema`) ; `handleSubmit` lance l'envoi.
 * Les champs suivent le modèle commun : un `FormRow` par champ à libellé
 * (son erreur reliée), un `<fieldset>` et sa `<legend>` pour un groupe de
 * choix. Le composant s'abonne au type de destination par `useWatch` et ne
 * lit pas `formState` : le React Compiler peut le mémoriser.
 */

/* -------------------------------------------------------------------------- */
/*                                CONSTANTES                                  */
/* -------------------------------------------------------------------------- */

const MAX_FILES_PER_BATCH = 20;

// Images : au-delà, le serveur ne fabrique plus de vignettes (original servi).
const MAX_IMAGE_SIZE_MB = 50;
const MAX_FILE_SIZE_MB = 500;
const MAX_IMAGE_SIZE_BYTES = MAX_IMAGE_SIZE_MB * 1024 * 1024;
const MAX_FILE_SIZE_BYTES = MAX_FILE_SIZE_MB * 1024 * 1024;

const ACCEPTED_MIME_TYPES: Accept = {
  // Images
  'image/jpeg': ['.jpg', '.jpeg'],
  'image/png': ['.png'],
  'image/webp': ['.webp'],
  'image/avif': ['.avif'],
  'image/gif': ['.gif'],
  'image/svg+xml': ['.svg'],
  // Photos iPhone (HEIC) : converties en JPEG dans le navigateur avant l'envoi.
  ...HEIC_ACCEPT,
  // Vidéos
  'video/mp4': ['.mp4'],
  'video/webm': ['.webm'],
  'video/quicktime': ['.mov'],
  // Audios
  'audio/mpeg': ['.mp3'],
  'audio/mp4': ['.m4a'],
  'audio/ogg': ['.ogg', '.oga'],
  'audio/wav': ['.wav'],
  // Docs
  'application/pdf': ['.pdf'],
  'text/plain': ['.txt'],
  'text/markdown': ['.md', '.markdown'],
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document': ['.docx'],
  // Archives
  'application/zip': ['.zip'],
};

/* -------------------------------------------------------------------------- */
/*                              SCHÉMA DE FORM                                */
/* -------------------------------------------------------------------------- */

const formSchema = z.discriminatedUnion('destinationKind', [
  z.object({
    destinationKind: z.literal('existing-discipline'),
    categoryId: z
      .number({ message: 'Choisis une catégorie' })
      .int()
      .positive({ message: 'Choisis une catégorie' }),
    disciplineId: z
      .number({ message: 'Choisis une discipline' })
      .int()
      .positive({ message: 'Choisis une discipline' }),
  }),
  z.object({
    destinationKind: z.literal('seminar'),
    seminarId: z
      .number({ message: 'Sélectionne un stage.' })
      .int()
      .positive('Sélectionne un stage.'),
  }),
  z.object({
    destinationKind: z.literal('common_repository'),
    // Sous-dossier optionnel sous « Général » (vide = racine).
    containerName: z.string().trim().max(120).optional(),
  }),
  z.object({
    destinationKind: z.literal('event'),
    // Les évènements sont créés par les admins ; on en choisit un existant.
    eventId: z
      .number({ message: 'Sélectionne un évènement.' })
      .int()
      .positive('Sélectionne un évènement.'),
  }),
]);

type FormValues = z.infer<typeof formSchema>;

type Destination =
  | {
      kind: 'existing-discipline';
      categoryId: number;
      disciplineId: number;
    }
  | {
      kind: 'seminar';
      seminarId: number;
    }
  | {
      kind: 'common_repository';
      containerName?: string;
    }
  | {
      kind: 'event';
      eventId: number;
      /** Disciplines présentées lors de l'évènement (enrichissent l'évènement). */
      disciplineIds: number[];
    };

/* -------------------------------------------------------------------------- */
/*                                   TYPES                                    */
/* -------------------------------------------------------------------------- */

type UploadStatus = 'pending' | 'uploading' | 'done' | 'error';

type EnrichedItem = PictureWithOriginal & {
  status: UploadStatus;
  errorMessage?: string;
};

/* -------------------------------------------------------------------------- */
/*                                  HELPERS                                   */
/* -------------------------------------------------------------------------- */

const EXT_TO_MIME: Record<string, string> = {
  // Images
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
  avif: 'image/avif',
  gif: 'image/gif',
  svg: 'image/svg+xml',
  // Vidéos
  mp4: 'video/mp4',
  webm: 'video/webm',
  mov: 'video/quicktime',
  // Audios
  mp3: 'audio/mpeg',
  m4a: 'audio/mp4',
  ogg: 'audio/ogg',
  oga: 'audio/ogg',
  wav: 'audio/wav',
  // Docs
  pdf: 'application/pdf',
  txt: 'text/plain',
  md: 'text/markdown',
  markdown: 'text/markdown',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  // Archives
  zip: 'application/zip',
};

function resolveMimeFromExtension(filename: string): string | null {
  const dotIdx = filename.lastIndexOf('.');
  if (dotIdx === -1 || dotIdx === filename.length - 1) return null;
  const ext = filename.slice(dotIdx + 1).toLowerCase();
  return EXT_TO_MIME[ext] ?? null;
}

function ensureMimeType(file: File): File {
  if (file.type && file.type.length > 0) return file;
  const resolved = resolveMimeFromExtension(file.name);
  if (!resolved) return file;
  return new File([file], file.name, {
    type: resolved,
    lastModified: file.lastModified,
  });
}

function getMaxBytesForFile(file: File): number {
  return file.type.startsWith('image/') ? MAX_IMAGE_SIZE_BYTES : MAX_FILE_SIZE_BYTES;
}

function isImageOrVideo(file: File): boolean {
  return file.type.startsWith('image/') || file.type.startsWith('video/');
}

function iconForMime(mime: string): string {
  if (mime.startsWith('audio/')) return '🎵';
  if (mime.startsWith('video/')) return '🎬';
  if (mime.startsWith('image/')) return '🖼️';
  if (mime === 'application/pdf') return '📕';
  if (mime === 'application/zip') return '🗜️';
  if (mime.startsWith('text/')) return '📝';
  if (mime.includes('word')) return '📘';
  return '📄';
}

/* -------------------------------------------------------------------------- */
/*                                COMPONENT                                   */
/* -------------------------------------------------------------------------- */

export default function DragNDropForm(): JSX.Element {
  const user = useSessionStore((s) => s.session?.user);

  const reloadFolderContent = useFinderStore((s) => s.reloadFolderContent);
  const utils = trpc.useUtils();

  // -------------------------------
  // Formulaire react-hook-form
  // -------------------------------
  const {
    control,
    handleSubmit,
    setValue,
  } = useForm<FormValues>({
    resolver: zodResolver(formSchema),
    mode: 'onTouched',
    defaultValues: {
      destinationKind: 'existing-discipline',
    } as Partial<FormValues> as FormValues,
  });

  const destinationKind = useWatch({ control, name: 'destinationKind' });


  // -------------------------------
  // Disciplines de la catégorie sélectionnée
  // -------------------------------
  // Une seule catégorie « Cours » → on liste TOUTES les disciplines dès que le
  // mode « discipline existante » est actif (le select catégorie qui amorçait
  // `categoryId` a été retiré). Le `categoryId` de la destination est dérivé de
  // la discipline choisie (onChange du select), pas l'inverse.
  const disciplinesQuery = trpc.discipline.getAll.useQuery(undefined, {
    enabled: destinationKind === 'existing-discipline',
  });
  const disciplines = disciplinesQuery.data ?? [];

  const containerFoldersQuery = trpc.storage.listCommonRepositoryFolders.useQuery(
    undefined,
    { enabled: destinationKind === 'common_repository' },
  );
  const containerFolders = containerFoldersQuery.data ?? [];

  // Évènements existants (créés par les admins) pour le picker.
  const stagesQuery = trpc.seminar.listForUpload.useQuery(undefined, {
    enabled: destinationKind === 'seminar',
  });
  const stagesForUpload = stagesQuery.data ?? [];
  const eventsQuery = trpc.event.listForUpload.useQuery(undefined, {
    enabled: destinationKind === 'event',
  });
  const eventsForUpload = eventsQuery.data ?? [];

  // TOUTES les disciplines : `disciplinesQuery` ci-dessus est filtrée par
  // catégorie, or un évènement n'a pas de catégorie.
  const allDisciplinesQuery = trpc.discipline.getAll.useQuery(undefined, {
    enabled: destinationKind === 'event',
  });
  const allDisciplines = allDisciplinesQuery.data ?? [];

  // Hors schéma RHF (évite le typage d'un tableau dans une union discriminée) —
  // fusionné à la destination au moment de la soumission.
  const [eventDisciplineIds, setEventDisciplineIds] = useState<number[]>([]);

  const toggleEventDiscipline = (id: number) => {
    setEventDisciplineIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id],
    );
  };

  // -------------------------------
  // Mutations tRPC
  // -------------------------------
  const createR2UploadMutation = trpc.storage.createR2Upload.useMutation();
  const registerR2UploadMutation = trpc.storage.registerR2Upload.useMutation();

  // -------------------------------
  // État items (hors form RHF)
  // -------------------------------
  const [items, setItems] = useState<EnrichedItem[]>([]);
  const [itemToCrop, setItemToCrop] = useState<PictureWithOriginal | null>(null);
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());

  const [filesError, setFilesError] = useState<string | null>(null);
  const [submitError, setSubmitError] = useState<string | null>(null);
  const [submitSuccess, setSubmitSuccess] = useState<number | null>(null);
  const [skippedCount, setSkippedCount] = useState<number | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Mise à disposition des PDF aux membres (admin) au moment de l'envoi.
  const isAdmin = (user?.isAdmin ?? false);
  const hasPdf = items.some((it) => it.file.type === 'application/pdf');
  const [publishToMembers, setPublishToMembers] = useState(false);
  const [publishAudience, setPublishAudience] = useState<
    'ALL_MEMBERS' | 'SPECIFIC'
  >('ALL_MEMBERS');
  const [publishRecipientIds, setPublishRecipientIds] = useState<string[]>([]);
  const publishMembersMutation = trpc.memberDocument.publish.useMutation();
  const membersQuery = trpc.memberDocument.listMembers.useQuery(undefined, {
    enabled: isAdmin && publishToMembers && publishAudience === 'SPECIFIC',
  });

  const [overwritePrompt, setOverwritePrompt] = useState<{
    names: string[];
    resolve: (choice: 'cancel' | 'overwrite') => void;
  } | null>(null);

  // Pause le pipeline jusqu'au choix de l'utilisateur (résolu par les boutons du dialogue).
  function askOverwrite(names: string[]): Promise<'cancel' | 'overwrite'> {
    return new Promise((resolve) => setOverwritePrompt({ names, resolve }));
  }

  const fileInputRef = useRef<HTMLInputElement | null>(null);

  // -------------------------------
  // Dropzone
  // -------------------------------
  const addFiles = (acceptedFiles: File[]) => {
    setFilesError(null);

    const normalizedFiles = acceptedFiles.map(ensureMimeType);

    const oversized = normalizedFiles.filter(
      (f) => f.size > getMaxBytesForFile(f)
    );
    if (oversized.length > 0) {
      setFilesError(
        `Fichiers trop volumineux : ${oversized
          .map((f) => {
            const max = getMaxBytesForFile(f) / 1024 / 1024;
            return `${f.name} (max ${max} Mo pour ce type)`;
          })
          .join(', ')}`
      );
      return;
    }

    const validNew = normalizedFiles.filter(
      (f) => f.size <= getMaxBytesForFile(f)
    );

    setItems((prev) => {
      const total = prev.length + validNew.length;
      if (total > MAX_FILES_PER_BATCH) {
        setFilesError(
          `Maximum ${MAX_FILES_PER_BATCH} fichiers par envoi (tu en aurais ${total}).`
        );
        return prev;
      }
      const next: EnrichedItem[] = validNew.map((file) => ({
        id: crypto.randomUUID(),
        file,
        originalFile: file,
        previewUrl: URL.createObjectURL(file),
        status: 'pending',
      }));
      return [...prev, ...next];
    });
  };

  // Photos HEIC (iPhone) : converties en JPEG avant d'entrer dans la liste (aperçu, recadrage, envoi).
  const [heicConverting, setHeicConverting] = useState(0);
  const onDrop = (dropped: File[]) => {
    const n = countHeic(dropped);
    if (n === 0) return addFiles(dropped);
    setHeicConverting((c) => c + n); // un second dépôt peut arriver pendant la conversion
    void toBrowserImages(dropped).then(({ files, failed }) => {
      setHeicConverting((c) => c - n);
      addFiles(files);
      if (failed.length > 0) setFilesError(heicFailureMessage(failed));
    });
  };

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept: ACCEPTED_MIME_TYPES,
  });

  useEffect(() => {
    if (!fileInputRef.current) return;
    const dt = new DataTransfer();
    items.forEach((it) => dt.items.add(it.file));
    fileInputRef.current.files = dt.files;
  }, [items]);

  // -------------------------------
  // Cropper (images uniquement)
  // -------------------------------
  const handleCrop = ({ pictureId, croppedFile }: CropResult) => {
    setItems((prev) =>
      prev.map((it) => {
        if (it.id !== pictureId) return it;
        return {
          ...it,
          file: croppedFile,
          previewUrl: URL.createObjectURL(croppedFile),
          status: 'pending',
          errorMessage: undefined,
        };
      })
    );
    setItemToCrop(null);
  };

  const handleResetItem = (id: string) => {
    setItems((prev) =>
      prev.map((it) =>
        it.id === id
          ? {
              ...it,
              file: it.originalFile,
              previewUrl: URL.createObjectURL(it.originalFile),
              status: 'pending',
              errorMessage: undefined,
            }
          : it
      )
    );
  };

  const handleRemoveItem = (id: string) => {
    setItems((prev) => prev.filter((it) => it.id !== id));
    setSelectedIds((prev) => {
      const next = new Set(prev);
      next.delete(id);
      return next;
    });
  };

  const toggleSelect = (id: string) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const removeSelected = () => {
    setItems((prev) => prev.filter((it) => !selectedIds.has(it.id)));
    setSelectedIds(new Set());
  };


  // -------------------------------
  // Upload (par fichier)
  // -------------------------------
  type R2UploadOutcome =
    | { ok: true; itemId: string; path: string; bytes: number }
    | { ok: false; itemId: string; error: string };

  async function uploadR2Single(
    item: EnrichedItem,
    destination: Destination,
    allowOverwrite = false,
  ): Promise<R2UploadOutcome> {
    try {
      const result = await uploadToR2({
        file: item.file,
        destination,
        allowOverwrite,
        create: createR2UploadMutation.mutateAsync,
        register: registerR2UploadMutation.mutateAsync,
      });

      return {
        ok: true,
        itemId: item.id,
        path: result.path,
        bytes: result.bytes,
      };
    } catch (err) {
      return {
        ok: false,
        itemId: item.id,
        error: err instanceof Error ? err.message : "L'envoi a échoué.",
      };
    }
  }

  // -------------------------------
  // Soumission
  // -------------------------------
  const onSubmit = async (values: FormValues) => {
    setSubmitError(null);
    setSubmitSuccess(null);
    setSkippedCount(null);
    setFilesError(null);

    if (!user?.id) {
      setSubmitError('Tu dois être connecté pour envoyer des fichiers.');
      return;
    }

    const toUpload = items.filter(
      (it) => it.status === 'pending' || it.status === 'error'
    );
    if (toUpload.length === 0) {
      setFilesError('Ajoute au moins un fichier à envoyer.');
      return;
    }

    setIsSubmitting(true);

    setItems((prev) =>
      prev.map((it) =>
        toUpload.find((t) => t.id === it.id)
          ? { ...it, status: 'uploading', errorMessage: undefined }
          : it
      )
    );

    let destination: Destination;
    if (values.destinationKind === 'existing-discipline') {
      destination = {
        kind: 'existing-discipline',
        categoryId: values.categoryId,
        disciplineId: values.disciplineId,
      };
    } else if (values.destinationKind === 'seminar') {
      destination = {
        kind: 'seminar',
        seminarId: values.seminarId,
      };
    } else if (values.destinationKind === 'event') {
      destination = {
        kind: 'event',
        eventId: values.eventId,
        disciplineIds: eventDisciplineIds,
      };
    } else {
      const containerName = values.containerName?.trim();
      destination = {
        kind: 'common_repository',
        containerName: containerName ? containerName : undefined,
      };
    }

    try {
      // Un fichier déjà présent → on demande (jamais d'écrasement silencieux).
      const skipped: string[] = [];
      const overwrite = new Set<string>();
      const { existing, duplicateIndexes } = await utils.storage.checkR2Conflicts.fetch({
        destination,
        fileNames: toUpload.map((it) => it.file.name),
      });
      // Même clé qu'un autre fichier du lot : on ne l'envoie pas (il écraserait l'autre).
      const duplicates = new Map<string, string>(
        duplicateIndexes.map((i): [string, string] => [
          toUpload[i].id,
          `« ${toUpload[i].file.name} » porte le même nom qu'un autre fichier de cet envoi. Renommez-le.`,
        ]),
      );
      if (existing.length > 0) {
        const choice = await askOverwrite(existing);
        const conflicted = new Set(existing);
        for (const it of toUpload) {
          if (!conflicted.has(it.file.name)) continue;
          if (choice === 'cancel') skipped.push(it.id);
          else overwrite.add(it.id);
        }
      }
      const r2ToUpload = toUpload.filter((it) => !skipped.includes(it.id) && !duplicates.has(it.id));

      const r2Outcomes = await Promise.all(
        r2ToUpload.map((it) => uploadR2Single(it, destination, overwrite.has(it.id))),
      );

      // Items ignorés (choix « Annuler ») → on les remet en `pending`
      // (jamais envoyés, restent dans la liste).
      const skippedSet = new Set(skipped);

      const successIds = new Set<string>(
        r2Outcomes.filter((o) => o.ok).map((o) => o.itemId),
      );
      const failures = new Map<string, string>([
        ...duplicates,
        ...r2Outcomes
          .filter((o): o is R2UploadOutcome & { ok: false } => !o.ok)
          .map((o): [string, string] => [o.itemId, o.error]),
      ]);

      setItems((prev) =>
        prev.map((it) => {
          if (skippedSet.has(it.id)) {
            return { ...it, status: 'pending' as UploadStatus, errorMessage: undefined };
          }
          if (successIds.has(it.id)) {
            return { ...it, status: 'done' as UploadStatus };
          }
          if (failures.has(it.id)) {
            return {
              ...it,
              status: 'error' as UploadStatus,
              errorMessage: failures.get(it.id),
            };
          }
          return it;
        })
      );

      const totalSuccess = successIds.size;
      if (totalSuccess > 0) {
        setSubmitSuccess(totalSuccess);
        reloadFolderContent();
        // Un dépôt biblio alimente `pending`, et `generalPending` si la
        // destination est le dossier « général ».
        void utils.storage.getAttentionCounts.invalidate();
      }

      // Mise à disposition des PDF déposés (option admin). Le path R2 est déjà
      // connu du front (outcome). Erreurs non bloquantes (ex. déjà publié).
      if (isAdmin && publishToMembers) {
        const pdfPaths = r2Outcomes
          .filter((o): o is R2UploadOutcome & { ok: true } => o.ok)
          .filter(
            (o) =>
              items.find((it) => it.id === o.itemId)?.file.type ===
              'application/pdf',
          )
          .map((o) => o.path);
        let published = 0;
        for (const path of pdfPaths) {
          try {
            await publishMembersMutation.mutateAsync({
              path,
              audience: publishAudience,
              recipientUserIds:
                publishAudience === 'SPECIFIC' ? publishRecipientIds : undefined,
            });
            published += 1;
          } catch {
            // non bloquant
          }
        }
        if (published > 0) {
          void utils.memberDocument.listAdmin.invalidate();
          void utils.memberDocument.unreadCountForMe.invalidate();
        }
      }

      if (skippedSet.size > 0) {
        setSkippedCount(skippedSet.size);
      }
      if (failures.size > 0) {
        setSubmitError(
          `${failures.size} fichier(s) en erreur — voir détail sur chaque vignette. Tu peux re-soumettre pour réessayer.`
        );
      }
    } catch (err) {
      setItems((prev) =>
        prev.map((it) =>
          it.status === 'uploading'
            ? {
                ...it,
                status: 'error' as UploadStatus,
                errorMessage: "L'envoi n'a pas abouti.",
              }
            : it
        )
      );
      setSubmitError(
        err instanceof Error ? err.message : 'Une erreur est survenue.'
      );
    } finally {
      setIsSubmitting(false);
      // Filet de sécurité : si un dialogue de conflit était resté ouvert
      // (cas anormal), on le referme pour ne pas bloquer l'UI.
      setOverwritePrompt(null);
    }
  };

  // -------------------------------
  // Render
  // -------------------------------
  return (
    <form onSubmit={handleSubmit(onSubmit)} className="space-y-4 w-80">
      <input ref={fileInputRef} type="file" multiple hidden />

      {/* Niveau 1 : le type de destination, un groupe de choix nommé par sa légende. */}
      <fieldset className="flex flex-wrap gap-4">
        <legend className="sr-only">Destination des fichiers</legend>
        {([
          ['existing-discipline', 'Vers une discipline'],
          ['seminar', 'Vers un stage'],
          ['event', 'Vers un évènement'],
          ['common_repository', 'Vers « Dépôt commun »'],
        ] as const).map(([kind, label]) => (
          <label key={kind} className="flex items-center gap-2">
            <input
              type="radio"
              name="destinationKind"
              checked={destinationKind === kind}
              onChange={() => setValue('destinationKind', kind)}
            />
            {label}
          </label>
        ))}
      </fieldset>

      {/* Niveau 2 : discipline existante */}
      {destinationKind === 'existing-discipline' && (
        <FormRow
          control={control}
          name="disciplineId"
          label="Discipline"
          description={disciplinesQuery.isLoading ? 'Chargement…' : undefined}
          renderField={(field, a11y) => (
              <select
                {...a11y}
                ref={field.ref}
                name={field.name}
                value={field.value ?? ''}
                onChange={(e) => {
                  const id =
                    e.target.value === '' ? undefined : Number(e.target.value);
                  field.onChange(id);
                  // categoryId dérivé de la discipline choisie (une seule
                  // catégorie « Cours » — plus de select catégorie).
                  const d = disciplines.find((x) => x.id === id);
                  if (d) setValue('categoryId', d.categoryId);
                }}
                onBlur={field.onBlur}
                className="border rounded p-2 w-full"
                disabled={disciplinesQuery.isLoading}
              >
                <option value="">— Choisir une discipline —</option>
                {disciplines.map((d) => (
                  <option key={d.id} value={d.id}>
                    {d.name}
                  </option>
                ))}
              </select>
          )}
        />
      )}

      {/* Niveau 2 : stage existant */}
      {destinationKind === 'seminar' && (
        <FormRow
          control={control}
          name="seminarId"
          label="Stage"
          description={
            stagesQuery.isLoading
              ? 'Chargement…'
              : stagesForUpload.length === 0
                ? 'Aucun stage. Les stages sont créés par les admins.'
                : undefined
          }
          renderField={(field, a11y) => (
            <select
              {...a11y}
              ref={field.ref}
              name={field.name}
              value={field.value ?? ''}
              onChange={(e) => field.onChange(e.target.value === '' ? undefined : Number(e.target.value))}
              onBlur={field.onBlur}
              disabled={stagesForUpload.length === 0}
              className="border rounded p-2 w-full"
            >
              <option value="" disabled>
                — Choisir un stage —
              </option>
              {stagesForUpload.map((st) => (
                <option key={st.id} value={st.id}>
                  {st.label}
                </option>
              ))}
            </select>
          )}
        />
      )}

      {/* Niveau 2 : évènement + disciplines d'enrichissement (admin) */}
      {destinationKind === 'event' && (
        <div className="flex flex-col gap-3">
          <FormRow
            control={control}
            name="eventId"
            label="Évènement"
            description={
              eventsQuery.isLoading
                ? 'Chargement…'
                : eventsForUpload.length === 0
                  ? 'Aucun évènement. Les évènements sont créés par les admins.'
                  : undefined
            }
            renderField={(field, a11y) => (
              <select
                {...a11y}
                ref={field.ref}
                name={field.name}
                value={field.value ?? ''}
                onChange={(e) => field.onChange(e.target.value === '' ? undefined : Number(e.target.value))}
                onBlur={field.onBlur}
                disabled={eventsForUpload.length === 0}
                className="border rounded p-2 w-full"
              >
                <option value="" disabled>
                  — Choisir un évènement —
                </option>
                {eventsForUpload.map((e) => (
                  <option key={e.id} value={e.id}>
                    {e.label}
                  </option>
                ))}
              </select>
            )}
          />
          {/* Un groupe de cases, nommé par sa légende ; gardé hors de React Hook Form. */}
          <fieldset>
            <legend className="block font-semibold mb-1">
              Disciplines présentées (optionnel)
            </legend>
            {allDisciplines.length === 0 ? (
              <p className="text-sm text-muted-foreground">Chargement…</p>
            ) : (
              <div className="grid max-h-40 grid-cols-2 gap-1 overflow-y-auto rounded border p-2">
                {allDisciplines.map((d) => (
                  <label key={d.id} className="flex items-center gap-2 text-sm">
                    <input
                      type="checkbox"
                      checked={eventDisciplineIds.includes(d.id)}
                      onChange={() => toggleEventDiscipline(d.id)}
                    />
                    <span>{d.name}</span>
                  </label>
                ))}
              </div>
            )}
            <p className="text-xs text-muted-foreground mt-1">
              Elles décrivent l&apos;ÉVÈNEMENT (pas chaque fichier) et
              s&apos;ajoutent aux disciplines déjà enregistrées sur lui.
            </p>
          </fieldset>
        </div>
      )}

      {/* Niveau 2 : Dépôt commun (fallback) */}
      {destinationKind === 'common_repository' && (
        <div>
          <FormRow
            control={control}
            name="containerName"
            label="Nom du dossier de dépôt"
            description="Choisis un dossier existant, tape un nouveau nom, ou laisse vide."
            renderField={(field, a11y) => (
              <input
                {...a11y}
                {...field}
                value={field.value ?? ''}
                type="text"
                list="akfc-common-repository-folders"
                className="border rounded p-2 w-full"
                placeholder="Nom du dossier de dépôt"
              />
            )}
          />
          <datalist id="akfc-common-repository-folders">
            {containerFolders.map((folder) => (
              <option key={folder} value={folder} />
            ))}
          </datalist>
        </div>
      )}

      {/* Dropzone */}
      <div
        {...getRootProps()}
        className={`border-2 border-dashed p-6 rounded-md text-center mt-4 ${
          isDragActive ? 'border-ring bg-info-muted' : 'border-border'
        }`}
      >
        <input {...getInputProps()} />
        {isDragActive ? (
          'Dépose ici'
        ) : (
          <>
            <p>
              Glisse des fichiers ou clique (max {MAX_FILES_PER_BATCH} fichiers
              par envoi)
            </p>
            <p className="text-xs text-muted-foreground mt-1">
              Images jusqu&apos;à {MAX_IMAGE_SIZE_MB} Mo · vidéos, audios, documents
              jusqu&apos;à {MAX_FILE_SIZE_MB} Mo
            </p>
          </>
        )}
      </div>

      {heicConverting > 0 && <p className="text-sm text-muted-foreground">{heicProgressMessage(heicConverting)}</p>}
      {filesError && <p className="text-sm text-destructive">{filesError}</p>}

      {/* Previews + statuts */}
      {items.length > 0 && (
        <div className="grid grid-cols-3 gap-4 mt-4">
          {items.map((it) => {
            const showsImagePreview = isImageOrVideo(it.file);
            return (
              <div
                key={it.id}
                className="relative w-32 h-32 border rounded overflow-hidden group bg-muted"
              >
                {showsImagePreview ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    src={it.previewUrl}
                    alt=""
                    className="w-full h-full object-contain cursor-pointer"
                    onClick={() => {
                      if (it.file.type.startsWith('image/')) {
                        setItemToCrop(it);
                      }
                    }}
                  />
                ) : it.file.type === 'application/pdf' ? (
                  <PdfThumbnail file={it.file} width={128} />
                ) : (
                  <div className="w-full h-full flex flex-col items-center justify-center p-2 text-center">
                    <span className="text-3xl mb-1">
                      {iconForMime(it.file.type)}
                    </span>
                    <span
                      className="text-xs text-foreground truncate w-full"
                      title={it.file.name}
                    >
                      {it.file.name}
                    </span>
                  </div>
                )}

                {it.status !== 'pending' && (
                  <div
                    className={`absolute bottom-0 left-0 right-0 text-xs text-white text-center py-0.5 ${
                      it.status === 'uploading'
                        ? 'bg-brand/80'
                        : it.status === 'done'
                          ? 'bg-brand/80'
                          : 'bg-destructive/80'
                    }`}
                    title={it.errorMessage}
                  >
                    {it.status === 'uploading' && '⏳ Upload…'}
                    {it.status === 'done' && '✅ OK'}
                    {it.status === 'error' && '⚠️ Erreur'}
                  </div>
                )}

                {it.status === 'error' && it.errorMessage && (
                  <div className="absolute -bottom-12 left-0 right-0 text-[10px] text-destructive bg-destructive-muted border border-destructive/40 rounded p-1 break-words leading-tight z-20">
                    {it.errorMessage}
                  </div>
                )}

                <div className="absolute top-1 left-1 right-1 flex justify-between items-start z-10 pointer-events-auto">
                  <input
                    type="checkbox"
                    className="scale-125 z-10"
                    checked={selectedIds.has(it.id)}
                    onChange={(e) => {
                      e.stopPropagation();
                      toggleSelect(it.id);
                    }}
                  />
                  <div className="flex flex-col gap-1 z-10">
                    <button
                      type="button"
                      className="bg-destructive text-destructive-foreground text-xs px-1 rounded"
                      onClick={(e) => {
                        e.stopPropagation();
                        handleRemoveItem(it.id);
                      }}
                    >
                      🗑
                    </button>
                    {it.file.type.startsWith('image/') && (
                      <button
                        type="button"
                        className="bg-yellow-500 text-white text-xs px-1 rounded"
                        onClick={(e) => {
                          e.stopPropagation();
                          handleResetItem(it.id);
                        }}
                      >
                        Reset
                      </button>
                    )}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {selectedIds.size > 0 && (
        <button
          type="button"
          className="px-3 py-1 bg-destructive text-destructive-foreground rounded mt-2"
          onClick={removeSelected}
        >
          Supprimer sélection ({selectedIds.size})
        </button>
      )}

      {itemToCrop && (
        <Cropper
          picture={itemToCrop}
          onCancel={() => setItemToCrop(null)}
          onCrop={handleCrop}
        />
      )}

      {/* Dialogue de conflit — fichiers déjà présents */}
      {overwritePrompt && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40">
          <div className="w-80 rounded-lg bg-card p-4 shadow-xl">
            <h3 className="mb-2 font-semibold">Fichiers déjà présents</h3>
            <p className="mb-2 text-sm text-muted-foreground">
              {overwritePrompt.names.length} fichier(s) existent déjà dans la
              bibliothèque. Les remplacer garde leur contenu actuel dans leurs
              versions :
            </p>
            <ul className="mb-3 max-h-32 overflow-auto rounded border border-border bg-muted p-2 text-xs">
              {overwritePrompt.names.map((n) => (
                <li key={n} className="truncate" title={n}>
                  {n}
                </li>
              ))}
            </ul>
            <div className="flex justify-end gap-2">
              <button
                type="button"
                className="rounded border px-3 py-1.5 text-sm hover:bg-muted"
                onClick={() => {
                  overwritePrompt.resolve('cancel');
                  setOverwritePrompt(null);
                }}
              >
                Annuler (ignorer)
              </button>
              <button
                type="button"
                className="rounded bg-brand px-3 py-1.5 text-sm text-brand-foreground hover:bg-brand/90"
                onClick={() => {
                  overwritePrompt.resolve('overwrite');
                  setOverwritePrompt(null);
                }}
              >
                Remplacer
              </button>
            </div>
          </div>
        </div>
      )}

      {isAdmin && hasPdf && (
        <div className="rounded-lg border border-success/40 bg-success-muted/50 p-3">
          <label className="flex items-center gap-2 text-sm font-medium text-foreground">
            <input
              type="checkbox"
              checked={publishToMembers}
              onChange={(e) => setPublishToMembers(e.target.checked)}
              className="accent-emerald-600"
            />
            Rendre les PDF disponibles aux membres après l’envoi
          </label>
          {publishToMembers && (
            <div className="mt-3 space-y-2">
              <label className="flex items-center gap-2 text-sm text-foreground">
                <input
                  type="radio"
                  name="pubAudience"
                  checked={publishAudience === 'ALL_MEMBERS'}
                  onChange={() => setPublishAudience('ALL_MEMBERS')}
                  className="accent-emerald-600"
                />
                Tous les membres
              </label>
              <label className="flex items-center gap-2 text-sm text-foreground">
                <input
                  type="radio"
                  name="pubAudience"
                  checked={publishAudience === 'SPECIFIC'}
                  onChange={() => setPublishAudience('SPECIFIC')}
                  className="accent-emerald-600"
                />
                Des membres précis
              </label>
              {publishAudience === 'SPECIFIC' && (
                <div className="max-h-40 space-y-1 overflow-auto rounded border border-border bg-card p-2">
                  {(membersQuery.data ?? []).map((m) => (
                    <label
                      key={m.id}
                      className="flex cursor-pointer items-center gap-2 text-sm text-foreground"
                    >
                      <input
                        type="checkbox"
                        checked={publishRecipientIds.includes(m.id)}
                        onChange={() =>
                          setPublishRecipientIds((ids) =>
                            ids.includes(m.id)
                              ? ids.filter((x) => x !== m.id)
                              : [...ids, m.id],
                          )
                        }
                        className="accent-emerald-600"
                      />
                      {m.name}
                    </label>
                  ))}
                </div>
              )}
            </div>
          )}
        </div>
      )}

      <button
        type="submit"
        disabled={isSubmitting}
        className="px-4 py-2 bg-brand text-brand-foreground rounded disabled:bg-secondary disabled:cursor-not-allowed w-full mt-4"
      >
        {isSubmitting ? 'Envoi…' : 'Envoyer'}
      </button>

      {submitSuccess !== null && (
        <p className="text-sm text-success">
          ✅ {submitSuccess} fichier(s) enregistré(s) avec succès.
        </p>
      )}
      {skippedCount !== null && skippedCount > 0 && (
        <p className="text-sm text-muted-foreground">
          ⏭️ {skippedCount} fichier(s) déjà présent(s) ont été ignorés.
        </p>
      )}
      {submitError && <p className="text-sm text-destructive">⚠️ {submitError}</p>}
    </form>
  );
}