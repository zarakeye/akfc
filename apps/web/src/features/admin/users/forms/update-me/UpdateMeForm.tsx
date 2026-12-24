"use client";

import { JSX, startTransition, useActionState, useEffect } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { useRouter, useSearchParams } from "next/navigation";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import {
  updateMeFormSchema,
  type UpdateMeFormValues,
} from "@akfc/contracts/forms/updateMeForm.schema.ts";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";
import { AvatarUploader } from "#features/avatar/AvatarUploader.tsx";
import { BlankConsentFormCard } from "#features/image-consent/BlankConsentFormCard.tsx";
import { AskGuardianBirthDate } from "#features/image-consent/AskGuardianBirthDate.tsx";
import { updateMeFormAction } from "./updateMeForm.action";
import {
  initialUpdateMeFormState,
  type UpdateMeField,
  type UpdateMeFormState,
} from "./updateMeForm.types";

const fieldClass = "border rounded px-3 py-2";

/** Destination de retour selon le contexte d'appel (?from=). */
function resolveBackHref(from: string | null): { href: string; label: string } {
  if (from === "dashboard") {
    return { href: "/dashboard", label: "Retour au panneau de contrôle" };
  }
  return { href: "/profil", label: "Retour au profil" };
}

/**
 * « Mon profil » du membre connecté : le modèle hybride, React Hook Form + `useActionState` + la
 * server action `updateMeFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React, puis remplies avec le profil chargé (`reset`). Le composant lit `formState` (`isDirty` :
 *   le bouton ne s'active qu'après une modification) : d'où `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `updateMeFormSchema` (packages/contracts), que la
 *   server action applique aussi ; le type des valeurs en est tiré (`UpdateMeFormValues`).
 * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
 *   chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à la server action.
 *   L'avatar a son propre flux (`AvatarUploader`), hors de l'envoi.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Réussite → la session est relue, puis retour à la page d'origine.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * La date de naissance vérifiée par un instructeur, ou celle d'un mineur, n'est pas modifiable ici.
 */
export default function UpdateMeForm(): JSX.Element {
  // Hors du React Compiler. Ce composant lit `form.formState` (`isDirty`), un objet espion : React
  // Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur suppose
  // l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le rendu
  // ne se relançait pas à la frappe, `isDirty` restait faux et le bouton ne s'activait jamais.
  "use no memo";
  const router = useRouter();
  const searchParams = useSearchParams();
  const back = resolveBackHref(searchParams.get("from"));

  const profileQuery = trpc.user.getCurrentUserProfile.useQuery();
  // Date de naissance vérifiée par un instructeur : non modifiable ici.
  const birthDateLock = trpc.imageConsent.onlineState.useQuery().data?.birthDateLock ?? null;
  const birthDateLocked = birthDateLock !== null;

  const [state, formAction, isPending] = useActionState<UpdateMeFormState, FormData>(
    updateMeFormAction,
    initialUpdateMeFormState,
  );

  const form = useForm<UpdateMeFormValues>({
    resolver: zodResolver(updateMeFormSchema),
    defaultValues: {
      firstName: "",
      lastName: "",
      pseudo: "",
      aboutMe: "",
      phone: "",
      birthDate: "",
    },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // `isDirty` : lire cette propriété y abonne le composant.
  const {
    reset,
    setError,
    clearErrors,
    formState: { isDirty },
  } = form;

  useEffect(() => {
    if (!profileQuery.data) return;

    const p = profileQuery.data;

    reset(
      {
        firstName: p.firstName ?? "",
        lastName: p.lastName ?? "",
        pseudo: p.pseudo ?? "",
        aboutMe: p.aboutMe ?? "",
        phone: p.phone ?? "",
        birthDate: (p.birthDate as string | null) ?? "",
      },
      { keepDirty: false },
    );
  }, [profileQuery.data, reset]);

  useEffect(() => {
    if (state.status === "success") {
      clearErrors();
      return;
    }

    if (state.status !== "error") return;
    if (!state.fieldErrors) return;

    clearErrors();
    // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
    for (const [field, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(field as UpdateMeField, { type: "server", message });
    }
  }, [state, setError, clearErrors]);

  useEffect(() => {
    if (state.status !== "success") return;
    profileQuery.refetch();
    // La session du store date du chargement de la page : elle porte encore
    // `isFirstLogin` et l'ancien nom. Une server action ne la rafraîchit pas.
    // On la relit AVANT de partir, sinon FirstLoginRedirect ramènerait aussitôt
    // ici, et le header garderait l'ancien nom.
    // Redirige ensuite vers la page d'où l'on vient (profil ou dashboard).
    void useSessionStore
      .getState()
      .fetchSession()
      .then(() => router.push(back.href));
  }, [state.status, profileQuery, router, back.href]);

  const loading = profileQuery.isLoading;
  const loadError = profileQuery.error;
  const isFirstLogin = useSessionStore((s) => s.session?.user?.isFirstLogin ?? false);

  const canSubmit = !loading && !loadError && isDirty;

  return (
    <section className="space-y-4">
      <Link
        href={back.href}
        className="inline-flex items-center gap-1.5 text-sm text-muted-foreground transition-colors hover:text-foreground"
      >
        <ArrowLeft className="h-4 w-4" />
        {back.label}
      </Link>

      <header className="space-y-1">
        <h2 className="text-lg font-semibold">Mon profil</h2>
        <p className="text-sm text-muted-foreground">
          Mets à jour tes informations. Le rôle est géré par l’admin.
        </p>
      </header>

      {isFirstLogin && (
        <div className="rounded border border-info/40 bg-info-muted p-3 text-sm text-info">
          <p className="font-medium">Bienvenue !</p>
          <p className="mt-1">
            Complète ton profil ci-dessous et enregistre-le : le site te ramène ici tant
            que ce n&apos;est pas fait.
          </p>
        </div>
      )}

      {loading && <div>Chargement…</div>}

      {loadError && (
        <div className="text-sm text-destructive">
          Impossible de charger le profil : {loadError.message}
        </div>
      )}

      {state.status === "error" && state.error && (
        <div className="rounded border border-destructive/40 bg-destructive-muted p-3 text-sm text-destructive">
          {state.error}
        </div>
      )}

      {state.status === "success" && state.message && (
        <div className="rounded border border-success/40 bg-success-muted p-3 text-sm text-success">
          {state.message}
        </div>
      )}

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
        <div className="grid gap-2">
          <FormRow
            control={form.control}
            name="firstName"
            label="Prénom"
            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
          />

          <FormRow
            control={form.control}
            name="lastName"
            label="Nom"
            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
          />

          <FormRow
            control={form.control}
            name="pseudo"
            label="Pseudo"
            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
          />

          <FormRow
            control={form.control}
            name="phone"
            data-tour="profil.form.phone"
            label="Téléphone"
            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
          />

          <FormRow
            control={form.control}
            name="birthDate"
            label="Date de naissance"
            description={
              birthDateLock === "CLUB"
                ? "Renseignée par le club : pour la corriger, adressez-vous à un instructeur."
                : undefined
            }
            renderField={(field, a11y) => (
              <input
                {...a11y}
                {...field}
                type="date"
                disabled={birthDateLocked}
                className={`${fieldClass} disabled:bg-muted disabled:text-muted-foreground`}
              />
            )}
          />
          {birthDateLock === "GUARDIAN" && <AskGuardianBirthDate hasDate={Boolean(profileQuery.data?.birthDate)} />}

          <FormRow
            control={form.control}
            name="aboutMe"
            label="À propos"
            renderField={(field, a11y) => <textarea {...a11y} {...field} className={`min-h-24 ${fieldClass}`} />}
          />

          <div className="grid gap-2" data-tour="profil.form.avatar">
            <span className="text-sm">Photo de profil</span>
            {/* Flux AUTONOME : l'avatar se sauve seul (upload → register →
                User.avatar), indépendamment du submit de ce formulaire. */}
            <AvatarUploader />
          </div>
        </div>

        {/* Le bouton juste sous les champs : placé après la carte du formulaire de droit à l'image,
            il passait inaperçu. */}
        <div className="flex items-center gap-3" data-tour="profil.form.submit">
          <button
            type="submit"
            // Couleurs du thème : en mode sombre, un bouton noir disparaissait sur le fond de la page.
            className="rounded bg-primary px-4 py-2 font-medium text-primary-foreground hover:bg-primary/90 disabled:opacity-50"
            disabled={isPending || !canSubmit}
          >
            {isPending ? "Enregistrement..." : "Enregistrer"}
          </button>
          {!isDirty && (
            <span className="text-xs text-muted-foreground">
              Modifiez un champ pour pouvoir enregistrer.
            </span>
          )}
        </div>

        {/* Première connexion comme édition : le droit à l'image, le texte à lire, la page où le donner. */}
        <BlankConsentFormCard linkToPage />
      </form>
    </section>
  );
}
