"use client";

import { JSX, useState } from "react";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { CourseForm } from "#features/admin/courses/forms/CourseForm.tsx";
import type { CourseInput } from "@akfc/contracts/courses/course.schema.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/**
 * Création d'un cours — `/(admin)/dashboard/courses/create`.
 * Migré hors de `useCourseStore` : appel `trpc.course.create` direct +
 * invalidation de `course.getAll`.
 */
export default function CreateCoursePage(): JSX.Element {
  const utils = trpc.useUtils();
  const createMutation = trpc.course.create.useMutation();
  const [createdId, setCreatedId] = useState<number | null>(null);

  /**
   * Soumission du formulaire de création d'un cours.
   * @param input - Les données du formulaire.
   */
  const handleSubmit = async (input: CourseInput): Promise<void> => {
    const created = await createMutation.mutateAsync(input); // Création du cours via TRPC
    await utils.course.getAll.invalidate(); // Invalidation du cache pour forcer le rechargement de la liste des cours
    setCreatedId(created.id);
  };

  return (
    <div>
      <Link
        href="/dashboard/courses"
        className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"
      >
        <ArrowLeft className="h-4 w-4" />
        Retour à la liste
      </Link>
      <h2 className="mb-4 text-2xl font-bold">Créer un cours</h2>

      {createdId != null ? (
        <SuccessRedirect
          target={`/dashboard/courses/${createdId}`}
          message="Cours créé."
        />
      ) : (
        <CourseForm onSubmit={handleSubmit} submitLabel="Créer" />
      )}
    </div>
  );
}