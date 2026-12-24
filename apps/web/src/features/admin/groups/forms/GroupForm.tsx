"use client";

import { JSX, startTransition, useActionState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { Controller, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { z } from "zod";

import { FormRow } from "#components/ui/FormRow.tsx";
import { Input } from "#components/ui/Input.tsx";
import { Button } from "#components/ui/Button.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { createGroupSchema } from "@akfc/contracts/groups/createGroup.schema.ts";
import { createGroupFormAction } from "#features/admin/groups/actions/createGroupForm.action.ts";
import {
  initialCreateGroupFormState,
  type CreateGroupField,
  type CreateGroupFormState,
} from "#features/admin/groups/actions/createGroupForm.types.ts";

/**
 * Le schéma partagé donne la règle du nom ; le parent (une liste) et la case à cocher n'ont pas de
 * saisie à vérifier : leurs valeurs, telles que le formulaire les tient, sont décrites ici.
 */
const formValuesSchema = createGroupSchema
  .pick({ name: true })
  .extend({ parentGroupId: z.string(), isCollaborative: z.boolean() });

/**
 * Création d'un groupe (nom, groupe parent, case « collaboratif ») : le modèle hybride, React Hook
 * Form + `useActionState` + la server action `createGroupFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** : celle du nom vient du schéma partagé `createGroupSchema` (packages/contracts),
 *   que la server action applique aussi ; le type des valeurs est tiré de `formValuesSchema`.
 * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
 *   la case à cocher, dont le libellé suit la case, par un `Controller` seul. Chaque élément de
 *   saisie porte le `name` que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Réussite → retour à la liste des groupes.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * Sans parent choisi, le service rattache au groupe « Administrateurs » (l'ancêtre de tout groupe).
 */
export function GroupForm(): JSX.Element {
  const router = useRouter();
  const utils = trpc.useUtils();
  const groupsQuery = trpc.memberGroup.list.useQuery();
  const groups = groupsQuery.data ?? [];

  const [state, formAction, isPending] = useActionState<CreateGroupFormState, FormData>(
    createGroupFormAction,
    initialCreateGroupFormState,
  );

  const form = useForm<z.input<typeof formValuesSchema>>({
    resolver: zodResolver(formValuesSchema),
    defaultValues: { name: "", parentGroupId: "", isCollaborative: false },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError } = form;

  useEffect(() => {
    if (state.status === "success") {
      void utils.memberGroup.list.invalidate();
      router.push("/dashboard/groups");
      return;
    }
    // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [field, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(field as CreateGroupField, { type: "server", message });
    }
  }, [state, utils, router, setError]);

  const errMsg = state.status === "error" && !state.fieldErrors ? state.error : null;

  return (
    <form
      action={formAction}
      onSubmit={(e) => {
        // Lu tout de suite, tant que l'évènement est disponible.
        const formData = new FormData(e.currentTarget);
        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
      }}
      noValidate
      className="max-w-xl space-y-4"
    >
      <FormRow
        control={form.control}
        name="name"
        data-tour="groups.form.name"
        label="Nom"
        renderField={(field, a11y) => (
          <Input {...a11y} {...field} type="text" placeholder="Bureau, Compétition…" />
        )}
      />

      <FormRow
        control={form.control}
        name="parentGroupId"
        data-tour="groups.form.parent"
        label="Groupe parent"
        description="Sans choix, le groupe est rattaché à « Administrateurs »."
        renderField={(field, a11y) => (
          <select
            {...a11y}
            {...field}
            className="w-full rounded-md border border-border px-3 py-2 text-sm"
          >
            <option value="">Administrateurs (par défaut)</option>
            {groups.map((g) => (
              <option key={g.id} value={g.id}>
                {g.name}
              </option>
            ))}
          </select>
        )}
      />

      {/* Une case dont le libellé la suit : le <label> qui l'entoure la nomme, par un `Controller`
          seul. Cochée, elle envoie "on" sous son nom, comme toute case à cocher. */}
      <Controller
        control={form.control}
        name="isCollaborative"
        render={({ field }) => (
          <label className="flex items-center gap-2 text-sm text-muted-foreground" data-tour="groups.form.collaborative">
            <input
              type="checkbox"
              name={field.name}
              ref={field.ref}
              checked={field.value}
              onChange={(e) => field.onChange(e.target.checked)}
              onBlur={field.onBlur}
            />
            Espace collaboratif (dossier dédié + droits éditeur/lecteur)
          </label>
        )}
      />

      {errMsg && <p className="text-destructive">{errMsg}</p>}

      <div className="flex justify-end" data-tour="groups.form.submit">
        <Button type="submit" disabled={isPending || state.status === "success"}>
          {isPending ? "Création…" : "Créer"}
        </Button>
      </div>
    </form>
  );
}
