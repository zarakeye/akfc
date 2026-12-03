-- Le club n'accueille pas d'enfants : la valeur KIDS de l'enum "Audience" est retirée.
-- Postgres ne sait pas retirer une valeur d'un enum : on crée le nouveau type, on y convertit
-- les trois colonnes, puis on remplace l'ancien.

BEGIN;

-- Filet de sécurité : un éventuel public « Enfants » devient « Ados » (aucun n'est attendu).
UPDATE "Course" SET "audience" = 'TEENAGERS' WHERE "audience" = 'KIDS';
UPDATE "Seminar" SET "audience" = 'TEENAGERS' WHERE "audience" = 'KIDS';
UPDATE "Event" SET "audience" = 'TEENAGERS' WHERE "audience" = 'KIDS';

CREATE TYPE "Audience_new" AS ENUM ('TEENAGERS', 'ADULTS', 'ALL_AGES');
ALTER TABLE "Course" ALTER COLUMN "audience" TYPE "Audience_new" USING ("audience"::text::"Audience_new");
ALTER TABLE "Seminar" ALTER COLUMN "audience" TYPE "Audience_new" USING ("audience"::text::"Audience_new");
ALTER TABLE "Event" ALTER COLUMN "audience" TYPE "Audience_new" USING ("audience"::text::"Audience_new");
ALTER TYPE "Audience" RENAME TO "Audience_old";
ALTER TYPE "Audience_new" RENAME TO "Audience";
DROP TYPE "Audience_old";

COMMIT;
