"use client";

import { type JSX, startTransition, useActionState, useEffect, useId, useState } from "react";
import { Controller, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import { trpc } from "#core/trpc/trpcClient.ts";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";
import {
  submitTicketSchema,
  TICKET_BODY_MAX,
  TICKET_SUBJECT_MAX,
  type SubmitTicketInput,
} from "@akfc/contracts/tickets/ticket.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { submitTicketFormAction } from "#features/contact/submitTicketForm.action.ts";
import {
  initialSubmitTicketFormState,
  type SubmitTicketField,
  type SubmitTicketFormState,
} from "#features/contact/submitTicketForm.types.ts";

function frenchDate(d: Date): string {
  return new Intl.DateTimeFormat("fr-FR", { weekday: "long", day: "numeric", month: "long" }).format(d);
}

/**
 * Formulaire « Écrire au club » : le modèle hybride, React Hook Form + `useActionState` + la server
 * action `submitTicketFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `submitTicketSchema` (packages/contracts), que la
 *   server action revalide avant d'appeler le service, qui crée la demande. Le type des valeurs est
 *   l'entrée de la demande (`SubmitTicketInput`).
 * - **Les champs** passent par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; le
 *   choix du destinataire, des boutons radio, est un groupe nommé par sa légende, branché par un
 *   `Controller` seul. Chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à
 *   la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Après un envoi réussi, le formulaire repart vide.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * RÉSERVÉ AUX MEMBRES CONNECTÉS (le serveur refuse les visiteurs ; le public écrit à l'adresse du
 * club) : on écrit sous l'identité du compte, nom et adresse sont affichés, pas saisis. Le champ
 * « website » est un piège à robots, invisible pour les humains.
 */
export function ContactForm(): JSX.Element | null {
  const user = useSessionStore((s) => s.session?.user ?? null);
  const categoryErrorId = useId();
  // Lire les destinataires reste une lecture tRPC : seule l'écriture passe par le formulaire.
  const { data: categories } = trpc.ticket.categories.useQuery();

  const [state, formAction, isPending] = useActionState<SubmitTicketFormState, FormData>(
    submitTicketFormAction,
    initialSubmitTicketFormState,
  );
  // « Écrire un autre message » range l'état de réussite sans le perdre : le suivant le remplacera.
  const [dismissed, setDismissed] = useState<SubmitTicketFormState | null>(null);

  const form = useForm<SubmitTicketInput>({
    resolver: zodResolver(submitTicketSchema),
    defaultValues: { categoryKey: "", subject: "", body: "", website: "" },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError, setValue, reset } = form;

  // Une seule catégorie : pas de choix à proposer, elle est choisie d'office.
  const onlyKey = categories?.length === 1 ? categories[0].key : null;
  useEffect(() => {
    if (onlyKey) setValue("categoryKey", onlyKey);
  }, [onlyKey, setValue]);

  // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
  useEffect(() => {
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [field, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(field as SubmitTicketField, { type: "server", message });
    }
  }, [state, setError]);

  // Après un envoi réussi, le formulaire repart vide pour le message suivant.
  useEffect(() => {
    if (state.status === "success") reset({ categoryKey: onlyKey ?? "", subject: "", body: "", website: "" });
  }, [state, reset, onlyKey]);

  if (state.status === "success" && state !== dismissed) {
    const sent = state.data;
    return (
      <div className="rounded-lg border border-success/40 bg-success-muted p-6 text-sm" role="status" data-tour="contact.sent">
        <p className="text-base font-semibold">Message envoyé, merci !</p>
        {sent?.ref && (
          <p className="mt-2">
            Référence : <strong>{sent.ref}</strong>
            {sent.dueAt && <> — nous vous répondrons au plus tard le {frenchDate(new Date(sent.dueAt))}.</>}
          </p>
        )}
        <p className="mt-2 text-muted-foreground">
          {sent?.acknowledged !== false
            ? "Un accusé de réception vient de vous être envoyé par e-mail (pensez à vérifier vos indésirables)."
            : "Votre message est bien enregistré, mais l'accusé de réception n'a pas pu partir : nous vous répondrons tout de même."}
        </p>
        <button
          type="button"
          onClick={() => setDismissed(state)}
          className="mt-4 text-success hover:underline"
        >
          Écrire un autre message
        </button>
      </div>
    );
  }

  if (!user) return null;

  const fieldClass = "w-full rounded-md border border-border bg-background px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ring";
  const userName = [user.firstName, user.lastName].filter(Boolean).join(" ").trim();
  const otherError = state.status === "error" && !state.fieldErrors ? state.error : null;

  return (
    <form
      action={formAction}
      onSubmit={(e) => {
        // Lu tout de suite, tant que l'évènement est disponible.
        const formData = new FormData(e.currentTarget);
        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
      }}
      className="flex flex-col gap-4"
      noValidate
    >
      <h2 className="text-lg font-semibold">Écrire au club</h2>

      <p className="text-sm text-muted-foreground">
        Vous écrivez en tant que <strong className="text-foreground">{userName || user.email}</strong>
        {userName && <> ({user.email})</>} : la réponse arrivera à cette adresse.
      </p>

      {onlyKey && <input type="hidden" name="categoryKey" value={onlyKey} />}
      {categories && categories.length > 1 && (
        // Des boutons radio : un groupe, nommé par sa légende, branché par un `Controller` seul.
        <Controller
          control={form.control}
          name="categoryKey"
          render={({ field, fieldState }) => (
            <fieldset
              className="flex flex-col gap-2 text-sm"
              data-tour="contact.form.category"
              aria-describedby={fieldState.error ? categoryErrorId : undefined}
            >
              <legend className="mb-1">Votre message concerne <span className="text-destructive">*</span></legend>
              <div className="flex flex-wrap gap-x-6 gap-y-2">
                {categories.map((c) => (
                  <label key={c.key} className="inline-flex items-center gap-2">
                    <input
                      type="radio"
                      name={field.name}
                      value={c.key}
                      checked={field.value === c.key}
                      onChange={() => field.onChange(c.key)}
                      onBlur={field.onBlur}
                      className="accent-brand"
                    />
                    {c.label}
                  </label>
                ))}
              </div>
              {fieldState.error && (
                <span id={categoryErrorId} className="text-sm text-destructive">
                  {fieldState.error.message}
                </span>
              )}
            </fieldset>
          )}
        />
      )}

      <FormRow
        control={form.control}
        name="subject"
        data-tour="contact.form.subject"
        label="Objet *"
        className="text-sm"
        renderField={(field, a11y) => (
          <input {...a11y} {...field} className={fieldClass} maxLength={TICKET_SUBJECT_MAX} />
        )}
      />

      <FormRow
        control={form.control}
        name="body"
        data-tour="contact.form.body"
        label="Message *"
        className="text-sm"
        renderField={(field, a11y) => (
          <textarea {...a11y} {...field} className={`${fieldClass} min-h-40 resize-y`} maxLength={TICKET_BODY_MAX} />
        )}
      />

      {/* Piège à robots : hors écran, ignoré des lecteurs d'écran et du clavier. */}
      <div aria-hidden="true" className="absolute -left-[10000px] h-px w-px overflow-hidden">
        <Controller
          control={form.control}
          name="website"
          render={({ field }) => (
            <label>
              Site web
              <input {...field} value={field.value ?? ""} tabIndex={-1} autoComplete="off" />
            </label>
          )}
        />
      </div>

      {otherError && (
        <p className="text-sm text-destructive" role="alert">
          {otherError}
        </p>
      )}

      <div className="flex flex-wrap items-center gap-3" data-tour="contact.form.submit">
        <button
          type="submit"
          disabled={isPending}
          className="rounded-md bg-brand px-5 py-2 text-sm font-medium text-brand-foreground hover:bg-brand/90 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {isPending ? "Envoi…" : "Envoyer"}
        </button>
        <span className="text-xs text-muted-foreground">
          Vous recevrez un accusé de réception avec la référence de votre demande.
        </span>
      </div>
    </form>
  );
}
