"use client";

import { startTransition, useActionState, useEffect, useId, type JSX } from "react";
import { Controller, useForm, useWatch } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";
import type { inferRouterOutputs } from "@trpc/server";
import type { AppRouter } from "@akfc/backend/modules/index.ts";

import { trpc } from "#core/trpc/trpcClient.ts";
import { formatDate } from "#features/image-consent/consentFormat.ts";
import { GuardianBirthDateField } from "#features/image-consent/GuardianBirthDateField.tsx";
import { ADULT_BIRTH_DATE_UNCONFIRMED, isAdultBirthDate } from "@akfc/contracts/legal/imageConsent.ts";
import { confirmBirthDateSchema } from "@akfc/contracts/legal/imageConsentForms.schema.ts";
import { confirmBirthDateFormAction } from "#features/image-consent/actions/confirmBirthDateForm.action.ts";
import {
  initialConfirmBirthDateFormState,
  type ConfirmBirthDateField,
  type ConfirmBirthDateFormState,
} from "#features/image-consent/actions/confirmBirthDateForm.types.ts";

/**
 * Page du parent référent : la date de naissance du membre mineur, à renseigner, corriger ou
 * effacer (champ vide), à la demande du mineur. Il se déclare représentant légal et valide. Une
 * date de majeur doit être confirmée : le membre passe alors majeur. Le droit à l'image n'est pas
 * touché.
 *
 * Modèle hybride : React Hook Form et le schéma partagé dans le navigateur, server action
 * confirmBirthDateFormAction pour l'enregistrement. Le lien personnel (token) tient lieu d'identité.
 */
export function BirthDateGuardianPage({ token }: { token: string }): JSX.Element {
  const request = trpc.imageConsent.birthDateRequest.useQuery({ token }, { retry: false, refetchOnWindowFocus: false });
  const r = request.data;
  return (
    <main className="mx-auto max-w-2xl px-4 py-10 text-sm">
      <h1 className="text-xl font-semibold">Date de naissance</h1>
      <p className="mt-1 text-muted-foreground">AKFC — Association Kung Fu Chambéry</p>
      {request.isPending ? (
        <p className="mt-6 text-muted-foreground">Chargement…</p>
      ) : request.error ? (
        <p className="mt-6 rounded-md border border-warning/40 bg-warning-muted p-3 text-warning" role="alert">
          {request.error.message}
        </p>
      ) : r ? (
        <BirthDateForm key={token} token={token} data={r} />
      ) : null}
    </main>
  );
}

type RequestData = inferRouterOutputs<AppRouter>["imageConsent"]["birthDateRequest"];

/**
 * La date de naissance renseignée ou vérifiée par le parent : le modèle hybride, React Hook Form +
 * `useActionState` + la server action `confirmBirthDateFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form dans son magasin. Le composant s'abonne par
 *   `useWatch` à la date, qu'il affiche ; il lit `formState` (les erreurs de la date, `isSubmitted`
 *   pour revalider après un clic) : d'où `"use no memo"`.
 * - **Les règles** : le schéma partagé `confirmBirthDateSchema`, plus deux règles vérifiées ici pour
 *   prévenir le parent avant l'envoi (`clientSchema`) ; le service les refait et fait foi.
 * - **Les champs** : la date, un composant piloté par `setValue` ; une case à cocher branchée par un
 *   `Controller`, son erreur reliée. Le jeton du lien part dans un champ caché.
 * - **L'envoi** : FormData lu tout de suite, `handleSubmit`, puis `startTransition`. **Un vrai
 *   `<form>`**, `noValidate`.
 */
function BirthDateForm({ token, data: r }: { token: string; data: RequestData }): JSX.Element {
  // Hors du React Compiler. Ce composant lit `form.formState` (les erreurs, l'envoi déjà fait), un
  // objet espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le
  // compilateur suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) :
  // mémorisé, le rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent.
  "use no memo";
  const [state, formAction, isPending] = useActionState<ConfirmBirthDateFormState, FormData>(
    confirmBirthDateFormAction,
    initialConfirmBirthDateFormState,
  );

  // Le schéma partagé, plus deux règles vérifiées ici pour prévenir le parent avant l'envoi, et
  // refaites par le service : une date à donner quand le club n'en a pas, une date de majeur à confirmer.
  const clientSchema = confirmBirthDateSchema.superRefine((v, ctx) => {
    if (!v.birthDate && r.birthDate === null) {
      ctx.addIssue({ code: "custom", path: ["birthDate"], message: "Indiquez sa date de naissance." });
    }
    if (v.birthDate && isAdultBirthDate(v.birthDate) && !v.confirmAdult) {
      ctx.addIssue({ code: "custom", path: ["confirmAdult"], message: ADULT_BIRTH_DATE_UNCONFIRMED });
    }
  });
  const legalErrorId = useId();
  const form = useForm<z.input<typeof clientSchema>, unknown, z.output<typeof clientSchema>>({
    resolver: zodResolver(clientSchema),
    defaultValues: { token, birthDate: r.birthDate ?? "", confirmAdult: false, isLegalRepresentative: false },
    // Erreurs au premier envoi, puis corrigées à la saisie (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setValue, setError, control, formState } = form;
  const [birthDateValue, confirmAdult] = useWatch({ control, name: ["birthDate", "confirmAdult"] });
  const birthDate = String(birthDateValue ?? "");
  const clearing = birthDate === "" && r.birthDate !== null;
  const revalidate = { shouldValidate: formState.isSubmitted };

  useEffect(() => {
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [name, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(name as ConfirmBirthDateField, { type: "server", message });
    }
  }, [state, setError]);

  if (state.status === "success" && state.data) {
    const text =
      state.data.result === "ADULT"
        ? `${r.memberName} est majeur : sa date de naissance est enregistrée. Il gère désormais seul son compte et son droit à l'image ; il en est informé.`
        : state.data.result === "CLEARED"
          ? `La date de naissance de ${r.memberName} est effacée. ${r.memberName} en est informé.`
          : `La date de naissance de ${r.memberName} est enregistrée. ${r.memberName} en est informé.`;
    return (
      <div className="mt-6 space-y-2 rounded-md border border-success/40 bg-success-muted p-4 text-success" role="status">
        <p className="font-medium">Merci.</p>
        <p>{text}</p>
        <p>Ce lien ne sert plus.</p>
      </div>
    );
  }

  if (!r.stillMinor) {
    return (
      <p className="mt-6 rounded-md border border-warning/40 bg-warning-muted p-3 text-warning" role="alert">
        {r.memberName} est devenu majeur : il gère désormais lui-même son compte.
      </p>
    );
  }

  const errors = formState.errors;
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
      className="mt-6 space-y-5"
    >
      <input type="hidden" name="token" value={token} />
      <p>
        Bonjour {r.guardianName}. {r.memberName} vous demande de{" "}
        {r.birthDate ? "vérifier sa date de naissance enregistrée par le club" : "renseigner sa date de naissance"}. Elle
        sert à savoir quand il deviendra majeur et décidera seul de l&apos;usage de son image.
      </p>

      <div>
        <GuardianBirthDateField
          memberName={r.memberName}
          label={`Date de naissance de ${r.memberName}`}
          value={birthDate}
          onChange={(v) => setValue("birthDate", v, revalidate)}
          confirmAdult={confirmAdult ?? false}
          onConfirmAdult={(v) => setValue("confirmAdult", v, revalidate)}
          hint={
            r.birthDate
              ? "Corrigez-la si besoin, ou videz le champ pour l'effacer (le passage à 18 ans ne sera alors plus automatique)."
              : undefined
          }
          adultConsequence={`Confirmée, elle fait passer ${r.memberName} majeur : il gérera seul son compte et son droit à l'image.`}
        />
        {errors.birthDate && <p className="mt-1 text-destructive">{errors.birthDate.message}</p>}
        {errors.confirmAdult && <p className="mt-1 text-destructive">{errors.confirmAdult.message}</p>}
      </div>
      {clearing && (
        <p className="rounded-md border border-border bg-muted p-3 text-foreground">
          Champ vide : la date enregistrée sera effacée.
        </p>
      )}

      {/* Une case dont le libellé la suit : le <label> qui l'entoure la nomme, par un `Controller`
          seul. Cochée, elle envoie "on" sous son nom ; son erreur lui est reliée. */}
      <Controller
        control={control}
        name="isLegalRepresentative"
        render={({ field, fieldState }) => (
          <div>
            <label className="flex items-start gap-2">
              <input
                type="checkbox"
                className="mt-1"
                name={field.name}
                ref={field.ref}
                checked={field.value ?? false}
                onChange={(e) => field.onChange(e.target.checked)}
                onBlur={field.onBlur}
                aria-invalid={fieldState.invalid}
                aria-describedby={fieldState.error ? legalErrorId : undefined}
              />
              <span>
                Je suis {r.guardianName}, représentant légal ({r.guardianRelation}) de {r.memberName}.
              </span>
            </label>
            {fieldState.error && (
              <p id={legalErrorId} className="mt-1 text-destructive">
                {fieldState.error.message}
              </p>
            )}
          </div>
        )}
      />

      {errMsg && <p className="text-destructive">{errMsg}</p>}
      <button
        type="submit"
        disabled={isPending}
        className="rounded-md bg-brand px-3 py-2 font-medium text-brand-foreground hover:bg-brand/90 disabled:opacity-50"
      >
        {isPending ? "Enregistrement…" : clearing ? "J'efface la date" : "J'enregistre la date"}
      </button>
      <p className="text-xs text-muted-foreground">
        Lien personnel, valable jusqu&apos;au {formatDate(r.expiresAt)} et utilisable une seule fois.
      </p>
    </form>
  );
}
