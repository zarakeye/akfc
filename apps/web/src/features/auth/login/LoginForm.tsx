'use client';

import { JSX, startTransition, useActionState, useEffect, useState, useSyncExternalStore } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { Eye, EyeOff } from "lucide-react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import { trpcClient } from "#core/trpc/trpcClient.ts";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";
import { loginSchema, type LoginInput } from "@akfc/contracts/auth/auth.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { loginFormAction } from "#features/auth/login/loginForm.action.ts";
import {
  initialLoginFormState,
  type LoginField,
  type LoginFormState,
} from "#features/auth/login/loginForm.types.ts";
import {
  forgetEmail,
  readRememberedEmail,
  rememberEmail,
  subscribeRememberedEmail,
} from "#features/auth/login/rememberedEmail.ts";

/**
 * Connexion (en-tête du site) : le modèle hybride, React Hook Form + `useActionState` + la server
 * action `loginFormAction`, qui pose le cookie.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé avec la procédure `auth.login` (`loginSchema`) : les
 *   mêmes messages que le serveur. Le type des valeurs est l'entrée de la procédure (`LoginInput`).
 * - **Les champs** passent par `FormRow`, avec un libellé lu par les lecteurs d'écran mais masqué
 *   à l'écran (`labelSrOnly`) : l'en-tête reste compact, et chaque champ garde son nom accessible
 *   et son erreur, affichée dessous et reliée à lui. Chaque élément de saisie porte le `name` du
 *   champ, que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Une fois connecté, le formulaire relit la session (`getSession`) et la
 *   range dans le store.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * « Se souvenir de mon adresse » garde l'adresse dans le navigateur (`rememberedEmail.ts`) et la
 * propose à la visite suivante ; décocher la case l'oublie aussitôt.
 *
 * `compact` : dans la barre de l'en-tête (≥ xl), à côté du menu. Les champs, à leur largeur
 * naturelle, ne laissaient pas assez de place au menu entre 1280 et 1536 px : ses rubriques se
 * chevauchaient. Plus étroits jusqu'à 2xl.
 */
export default function LoginForm({ compact = false }: { compact?: boolean } = {}): JSX.Element {
  const [showPassword, setShowPassword] = useState(false);
  const [sessionError, setSessionError] = useState<string | null>(null);
  // L'adresse retenue lors d'une connexion précédente. Le serveur n'a pas accès au navigateur : il
  // rend « rien », et le client relit après l'hydratation (useSyncExternalStore), sans écart entre
  // les deux HTML. La case suit cette adresse tant que le membre n'y a pas touché.
  const savedEmail = useSyncExternalStore(subscribeRememberedEmail, readRememberedEmail, () => null);
  const [rememberChoice, setRememberChoice] = useState<boolean | null>(null);
  const remember = rememberChoice ?? savedEmail !== null;
  const loginSuccess = useSessionStore((state) => state.loginSuccess);
  const router = useRouter();

  const [state, formAction, isPending] = useActionState<LoginFormState, FormData>(
    loginFormAction,
    initialLoginFormState,
  );

  const form = useForm<LoginInput>({
    resolver: zodResolver(loginSchema),
    defaultValues: { email: "", password: "" },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError } = form;

  useEffect(() => {
    if (state.status === "success") {
      // Le cookie est posé ; la connexion ne renvoie pas la session : on la demande à getSession.
      void trpcClient.auth.getSession
        .query()
        .then((session) => {
          if (!session) {
            setSessionError("Connexion réussie, mais la session n’a pas pu être chargée. Rechargez la page.");
            return;
          }
          loginSuccess(session);
          router.push("/");
        })
        .catch(() => setSessionError("Connexion réussie, mais la session n’a pas pu être chargée. Rechargez la page."));
      return;
    }
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [name, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(name as LoginField, { type: "server", message });
    }
  }, [state, loginSuccess, router, setError]);

  // Le champ reçoit l'adresse retenue, s'il est encore vide (on ne remplace pas une frappe).
  useEffect(() => {
    if (savedEmail && !form.getValues("email")) form.setValue("email", savedEmail);
  }, [savedEmail, form]);

  // Retenue seulement après une connexion réussie : une adresse mal tapée n'est jamais proposée.
  useEffect(() => {
    if (state.status !== "success") return;
    if (remember) rememberEmail(form.getValues("email").trim().toLowerCase());
    else forgetEmail();
  }, [state.status, remember, form]);

  // Les erreurs de champ s'affichent sous leur champ (`FormRow`) ; reste celle qui ne vise aucun
  // champ : une panne du serveur, ou la session introuvable après la connexion.
  const message = (state.status === "error" && !state.fieldErrors ? state.error : null) ?? sessionError;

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
      className="flex flex-col gap-4"
    >
      <div className="flex items-start gap-2">
        <FormRow
          control={form.control}
          name="email"
          label="Adresse e-mail"
          labelSrOnly
          renderField={(field, a11y) => (
            <input
              {...a11y}
              {...field}
              type="email"
              data-tour="auth.login.email"
              placeholder="Adresse e-mail"
              autoComplete="email"
              className={`border rounded bg-card px-2 py-1 ${compact ? "w-40 2xl:w-auto" : ""}`}
            />
          )}
        />

        <FormRow
          control={form.control}
          name="password"
          label="Mot de passe"
          labelSrOnly
          renderField={(field, a11y) => (
            <div className="relative">
              <input
                {...a11y}
                {...field}
                type={showPassword ? "text" : "password"}
                data-tour="auth.login.password"
                placeholder="Mot de passe"
                autoComplete="current-password"
                className={`border rounded bg-card px-2 py-1 pr-9 ${compact ? "w-40 2xl:w-auto" : ""}`}
              />
              <button
                type="button"
                tabIndex={-1}
                onClick={() => setShowPassword((v) => !v)}
                aria-label={showPassword ? "Masquer le mot de passe" : "Afficher le mot de passe"}
                aria-pressed={showPassword}
                className="absolute inset-y-0 right-0 flex items-center px-2 text-muted-foreground transition-colors hover:text-foreground"
              >
                {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
              </button>
            </div>
          )}
        />
      </div>

      <label className="flex items-center gap-2 text-sm text-muted-foreground" data-tour="auth.login.remember">
        <input
          type="checkbox"
          checked={remember}
          onChange={(e) => {
            setRememberChoice(e.target.checked);
            if (!e.target.checked) forgetEmail();
          }}
          className="h-4 w-4"
        />
        <span title="Sur cet appareil seulement. Le mot de passe n'est jamais gardé.">Se souvenir de mon adresse</span>
      </label>

      <button
        type="submit"
        data-tour="auth.login.submit"
        disabled={isPending || state.status === "success"}
        className="px-4 py-2 rounded bg-brand text-brand-foreground transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-60"
      >
        {isPending ? "Connexion…" : "Se connecter"}
      </button>

      {message && <p className="text-destructive">{message}</p>}

      <Link href="/auth/forgot-password" className="text-sm text-info hover:underline">
        Mot de passe oublié ?
      </Link>
    </form>
  );
}
