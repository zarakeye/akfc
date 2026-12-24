import { z } from "zod";

/**
 * Le profil du membre connecté (« Mon profil ») : SOURCE UNIQUE de la règle, importée par la
 * server action `updateMeFormAction` et par le formulaire lui-même.
 *
 * L'avatar n'en fait pas partie : il suit un flux autonome (AvatarUploader → avatar.register →
 * User.avatar), indépendant de l'envoi du formulaire. User.avatar stocke une clé de stockage, pas
 * une URL.
 */
export const updateMeFormSchema = z.object({
  firstName: z.string().trim().min(1, "Le prénom doit avoir au moins 1 caractère"),

  lastName: z.string().trim().min(2, "Le nom de famille doit avoir au moins 2 caractères"),

  pseudo: z.string().min(2).optional().or(z.literal("")),

  aboutMe: z.string().max(1000).optional().or(z.literal("")),

  phone: z
    .string()
    .optional()
    .refine((val) => {
      if (!val) return true;
      // Espaces, tirets, points : seuls les chiffres comptent.
      const cleaned = val.replace(/\D/g, "");
      return /^0[1-9]\d{8}$/.test(cleaned);
    }, "Le numéro de téléphone doit être valide (ex: 0XXXXXXXXX)"),

  birthDate: z
    .string()
    .optional()
    .refine((val) => {
      if (!val) return true;
      return !Number.isNaN(Date.parse(val));
    }, "Date de naissance invalide"),
});

/** Les valeurs du formulaire du profil. */
export type UpdateMeFormValues = z.infer<typeof updateMeFormSchema>;
