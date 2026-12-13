#!/usr/bin/env bash
# apply-formulaires-10-noms-des-entrees.sh
# Des noms qui disent ce que sont les choses, un seul nom par chose.
#
# Pour les cinq formulaires riches (cours, actualité, événement, stage, discipline) :
#   - createXSchema → xInputSchema et CreateXInput → XInput : ce n'est pas « une création »,
#     c'est une entité complète telle que saisie, envoyée à la création comme à l'édition ;
#   - suppression des alias XFormInput (= CreateXInput) : les pages importent XInput des contrats ;
#   - suppression des alias `const createInput = …Schema` dans les routers.
# Pour le cours : la page d'édition envoie l'entrée telle quelle au lieu de la recopier champ par champ.
#
# Les scripts .sh posés à la racine sont ignorés : ils contiennent les anciens et les nouveaux noms.
# Les modifications en cours sont respectées : en cas d'échec, seuls les fichiers touchés par ce
# script reviennent à leur état d'avant le script (pas à celui du dernier commit).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# ─── Déjà appliqué ? ─────────────────────────────────────────────────────────
DEJA="$( (git grep -lw courseInputSchema || true) | grep -v '\.sh$' | grep -c . || true)"
if [ "$DEJA" != "0" ]; then echo "✔ déjà appliqué"; exit 0; fi

# ─── Sauvegarde et restauration ──────────────────────────────────────────────
BACKUP="$(mktemp -d)"
restore() {
  if [ -f "$BACKUP/list" ]; then
    while IFS= read -r f; do cp "$BACKUP/files/$f" "$f"; done < "$BACKUP/list"
    # La carte des procédures a pu être régénérée : on la recalcule sur le code restauré.
    if [ -f "$BACKUP/procedures" ]; then pnpm docs:procedures >/dev/null || true; fi
    echo "↩ fichiers restaurés dans leur état d'avant le script"
  fi
}
trap 'restore' ERR

# ─── Éditions : tout est calculé en mémoire, puis écrit d'un coup ────────────
python3 - "$BACKUP" <<'PY'
import re, subprocess, sys, shutil
from pathlib import Path

BACKUP = Path(sys.argv[1])

# (Nom, dossier des contrats, fichier du schéma, chemin du formulaire)
ENTITIES = [
    ("Course", "courses", "course", "apps/web/src/features/admin/courses/forms/CourseForm.tsx"),
    ("Post", "posts", "post", "apps/web/src/features/admin/posts/forms/PostForm.tsx"),
    ("Event", "events", "event", "apps/web/src/features/admin/events/forms/EventForm.tsx"),
    ("Seminar", "seminars", "seminar", "apps/web/src/features/admin/seminars/forms/SeminarForm.tsx"),
    ("Discipline", "disciplines", "discipline", "apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx"),
]

cache = {}      # chemin → contenu modifié (en mémoire)

def read(path):
    if path not in cache:
        cache[path] = Path(path).read_text()
    return cache[path]

def files_with(word):
    """Fichiers (hors .sh) qui contiennent le mot : sur le disque, ou déjà modifiés en mémoire."""
    r = subprocess.run(["git", "grep", "-lw", word], capture_output=True, text=True)
    candidates = {f for f in r.stdout.split("\n") if f} | set(cache)
    rx = re.compile(r"\b" + re.escape(word) + r"\b")
    return sorted(f for f in candidates if not f.endswith(".sh") and rx.search(read(f)))

def edit(path, fn):
    cache[path] = fn(read(path))

def lower1(s): return s[0].lower() + s[1:]

# 1. Les nouveaux noms ne doivent pas déjà exister.
for name, *_ in ENTITIES:
    for new in (f"{name}Input", f"{lower1(name)}InputSchema"):
        found = files_with(new)
        assert not found, f"le nom {new} existe déjà ({found[:3]}) : rien n'est modifié"

for name, folder, base, form in ENTITIES:
    old_schema, new_schema = f"create{name}Schema", f"{lower1(name)}InputSchema"
    old_type, new_type = f"Create{name}Input", f"{name}Input"
    alias = f"{name}FormInput"
    contracts = f"@akfc/contracts/{folder}/{base}.schema.ts"

    # 2. Supprimer l'alias XFormInput (et son commentaire) dans le formulaire.
    def drop_alias(s):
        pat = re.compile(r"(?:/\*\*[^\n]*\*/\n)?export type " + alias + r" = " + old_type + r";\n\n?")
        assert len(pat.findall(s)) == 1, f"{form} : alias {alias} introuvable"
        return pat.sub("", s)
    edit(form, drop_alias)

    # 3. Renommer partout (code, tests, doc).
    for word, new in ((old_schema, new_schema), (old_type, new_type), (alias, new_type)):
        for f in files_with(word):
            edit(f, lambda s, w=word, n=new: re.sub(r"\b" + w + r"\b", n, s))

    # 4. Les fichiers qui importaient l'alias depuis le formulaire l'importent désormais des contrats.
    form_mod = form.replace("apps/web/src/", "#").replace(".tsx", "")
    imp = re.compile(r'import \{([^}]*)\} from "' + re.escape(form_mod) + r'\.tsx";\n')
    for f in files_with(new_type):
        if f == form or not f.endswith((".ts", ".tsx")):
            continue
        def move_import(s):
            m = imp.search(s)
            if not m or not re.search(r"\btype " + new_type + r"\b", m.group(1)):
                return s
            names = [n.strip() for n in m.group(1).split(",") if n.strip() and n.strip() != f"type {new_type}"]
            block = f'import {{ {", ".join(names)} }} from "{form_mod}.tsx";\n' if names else ""
            block += f'import type {{ {new_type} }} from "{contracts}";\n'
            return s[:m.start()] + block + s[m.end():]
        edit(f, move_import)

    # 5. Les alias de router : `const createInput = xInputSchema;`.
    for f in files_with(new_schema):
        if not f.startswith("packages/backend/"):
            continue
        def drop_router_alias(s):
            m = re.search(r"^const (\w+) = " + new_schema + r";\n", s, re.M)
            if not m:
                return s
            s = s[:m.start()] + s[m.end():]
            return re.sub(r"\b" + m.group(1) + r"\b", new_schema, s)
        edit(f, drop_router_alias)

# 6. Cours : le commentaire du schéma dit à quoi il sert (et l'extrait de la doc suit).
def must(path, a, b):
    def fn(s):
        assert s.count(a) == 1, f"{path} : ancre trouvée {s.count(a)} fois : {a[:60]!r}"
        return s.replace(a, b)
    edit(path, fn)

NEW_COMMENT = "/** Un cours complet, tel que saisi : l'entrée de `course.create`, et ce que la page d'édition envoie à `course.update`. */"
must("packages/contracts/src/courses/course.schema.ts", "/** Entrée de `course.create`. */", NEW_COMMENT)
must("apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx",
     'snippetStart="/** Entrée de `course.create`. */"', f'snippetStart="{NEW_COMMENT}"')

# 7. Cours : la page d'édition envoie l'entrée telle quelle.
must("apps/web/src/app/(admin)/dashboard/courses/[id]/edit/page.tsx",
"""    await updateMutation.mutateAsync({
      id: courseId,
      audience: input.audience,
      day: input.day,
      beginTime: input.beginTime,
      endTime: input.endTime,
      instructorId: input.instructorId,
      requisites: input.requisites,
      content: input.content,
    });""",
"""    // Tout part tel quel. `disciplineId` est retiré par `course.update`, dont le schéma ne le
    // connaît pas : la discipline d'un cours ne se change pas.
    await updateMutation.mutateAsync({ id: courseId, ...input });""")

# 8. Tout a réussi : sauvegarder les originaux, puis écrire.
changed = sorted(f for f, s in cache.items() if s != Path(f).read_text())
for f in changed:
    dest = BACKUP / "files" / f
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(f, dest)
(BACKUP / "list").write_text("".join(f + "\n" for f in changed))
for f in changed:
    Path(f).write_text(cache[f])

print("✔ fichiers modifiés :")
for f in changed:
    print("  ", f)
PY

trap - ERR
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

# ─── Vérification, puis commit ───────────────────────────────────────────────
trap 'restore' ERR
# Les routers changent (alias `createInput` retirés) : la carte des procédures de la doc doit suivre.
touch "$BACKUP/procedures"
pnpm docs:procedures
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Contrats : des noms d'entrée qui disent ce qu'ils sont, un seul nom par type

- createXSchema → xInputSchema, CreateXInput → XInput (cours, actualité, événement, stage,
  discipline) : une entité complète telle que saisie, pour la création comme pour l'édition.
- Suppression des alias XFormInput et des alias `createInput` des routers.
- Page d'édition d'un cours : l'entrée part telle quelle au lieu d'être recopiée champ par champ.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"