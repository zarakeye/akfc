-- Créneaux : « début + durée » au lieu de « début + fin ».
--
-- Pour les cours et les séances (stages, évènements), la durée en minutes remplace l'heure de fin.
-- Les lignes existantes sont converties : durée = fin - début, en minutes (les heures sont au
-- format HHMM : 1830 = 18h30). La fin reste donc calculable, rien n'est perdu.
--
-- Garde : si une ligne a une fin qui précède ou égale son début, sa durée serait nulle ou négative.
-- La migration s'arrête alors avant toute modification (elle s'exécute dans une transaction) :
-- il faut d'abord corriger ces lignes.

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "Course" WHERE "endTime" <= "beginTime")
     OR EXISTS (SELECT 1 FROM "SeminarSession" WHERE "endTime" <= "beginTime")
     OR EXISTS (SELECT 1 FROM "EventSession" WHERE "endTime" <= "beginTime") THEN
    RAISE EXCEPTION 'Horaires incohérents : au moins un cours ou une séance a une fin qui ne suit pas son début. Corriger ces lignes avant de migrer.';
  END IF;
END $$;

-- Cours
ALTER TABLE "Course" ADD COLUMN "durationMinutes" INTEGER;
UPDATE "Course"
  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
ALTER TABLE "Course" ALTER COLUMN "durationMinutes" SET NOT NULL;
ALTER TABLE "Course" DROP COLUMN "endTime";

-- Séances de stage
ALTER TABLE "SeminarSession" ADD COLUMN "durationMinutes" INTEGER;
UPDATE "SeminarSession"
  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
ALTER TABLE "SeminarSession" ALTER COLUMN "durationMinutes" SET NOT NULL;
ALTER TABLE "SeminarSession" DROP COLUMN "endTime";

-- Séances d'évènement
ALTER TABLE "EventSession" ADD COLUMN "durationMinutes" INTEGER;
UPDATE "EventSession"
  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
ALTER TABLE "EventSession" ALTER COLUMN "durationMinutes" SET NOT NULL;
ALTER TABLE "EventSession" DROP COLUMN "endTime";
