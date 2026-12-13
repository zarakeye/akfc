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
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if git grep -qw courseInputSchema; then echo "✔ déjà appliqué"; exit 0; fi
if [ -z "${AKFC_APPLY_ONLY:-}" ] && [ -n "$(git status --porcelain)" ]; then
  echo "✖ des modifications non commitées sont présentes : commite ou mets-les de côté d'abord"; exit 1
fi
trap 'git checkout -- . ; echo "↩ fichiers restaurés"' ERR

python3 - <<'PY'
import re, subprocess
from pathlib import Path

# (Nom, dossier des contrats, fichier du schéma, chemin du formulaire)
ENTITIES = [
    ("Course", "courses", "course", "apps/web/src/features/admin/courses/forms/CourseForm.tsx"),
    ("Post", "posts", "post", "apps/web/src/features/admin/posts/forms/PostForm.tsx"),
    ("Event", "events", "event", "apps/web/src/features/admin/events/forms/EventForm.tsx"),
    ("Seminar", "seminars", "seminar", "apps/web/src/features/admin/seminars/forms/SeminarForm.tsx"),
    ("Discipline", "disciplines", "discipline", "apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx"),
]

def grep(word):
    r = subprocess.run(["git", "grep", "-lw", word], capture_output=True, text=True)
    return [f for f in r.stdout.split("\n") if f]

def lower1(s): return s[0].lower() + s[1:]

# 1. Les nouveaux noms ne doivent pas déjà exister.
for name, *_ in ENTITIES:
    for new in (f"{name}Input", f"{lower1(name)}InputSchema"):
        found = grep(new)
        assert not found, f"le nom {new} existe déjà ({found[:3]}) : rien n'est modifié"

changed = set()

def edit(path, fn):
    p = Path(path); s = p.read_text(); t = fn(s)
    if t != s:
        p.write_text(t); changed.add(path)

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
        for f in grep(word):
            edit(f, lambda s, w=word, n=new: re.sub(r"\b" + w + r"\b", n, s))

    # 4. Les fichiers qui importaient l'alias depuis le formulaire l'importent désormais des contrats.
    form_mod = form.replace("apps/web/src/", "#").replace(".tsx", "")
    imp = re.compile(r'import \{([^}]*)\} from "' + re.escape(form_mod) + r'\.tsx";\n')
    for f in grep(new_type):
        if f == form or not f.endswith((".ts", ".tsx")):
            continue
        def move_import(s):
            m = imp.search(s)
            if not m or not re.search(r"\btype " + new_type + r"\b", m.group(1)):
                return s
            names = [n.strip() for n in m.group(1).split(",") if n.strip() and n.strip() != f"type {new_type}"]
            inner = ", ".join(names)
            block = f'import {{ {inner} }} from "{form_mod}.tsx";\n' if names else ""
            block += f'import type {{ {new_type} }} from "{contracts}";\n'
            return s[:m.start()] + block + s[m.end():]
        edit(f, move_import)

    # 5. Les alias de router : `const createInput = xInputSchema;`.
    for f in grep(new_schema):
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

print("✔ fichiers modifiés :")
for f in sorted(changed):
    print("  ", f)
PY

trap - ERR
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'git checkout -- . ; echo "↩ fichiers restaurés"' ERR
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