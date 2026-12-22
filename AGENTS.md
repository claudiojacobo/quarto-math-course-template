# Working on this course with an AI assistant

Instructions for a model (Claude, ChatGPT, Copilot, …) asked to change this repository. Humans should read `README.md` instead; this file only adds what a model gets wrong without being told. Where this file and the README disagree, the README is right, and this file needs fixing.

## What this is

A course written in [Quarto](https://quarto.org): one set of `.qmd` sources becomes an accessible website, a PDF of the whole course, and a PDF of any one homework, exam or handout (`./build.sh --single FILE`, below). It is a Quarto **book**. The `mathkit` extension in `_extensions/` supplies the theme, the math macros and the filters. Read these sections of `README.md` before changing anything they cover: "Make it yours", "Writing course materials", "Slides", "Building and publishing".

## Do not edit

- `_extensions/`: installed by `quarto update claudiojacobo/quarto-extensions/mathkit`, and overwritten by the next one. If mathkit is wrong, say so; don't patch it here.
- `_site/`, `_instructor/`, `_accessible/`, `_single/`, `Exports/`, `.quarto/`, `_freeze/`, `slides/*.html`: output. Change the source and build.
- The wording of policies, pledges, the syllabus and the mathematics: these are the instructor's. Ask before rewording them.

## Where things go

- New content is added as follows:
  - **A new chapter** is `notes/<name>.qmd` **and** a line under `chapters:` in `_quarto.yml`. 
  - **A new homework or practice exam** is a file **and** a line under `appendices:`. 
  - **An exam, handout or deck for the instructor only** is listed in `_quarto-instructor.yml`. A page that is not listed is not built, and nothing warns about it.
- Files whose names start with `_` are shared headers that other pages include
  (`_homework-header.qmd`, `_exam-header.qmd`). Keep them.
- Course details (name, number, term, instructor) are in `_variables.yml`. Three of them are repeated in `_quarto.yml`, which cannot read variables: the course's code and name, the instructor's name, the site's address. Change both.
- `slides/` is a Quarto project of its own, with its own `_quarto.yml`.

## Conventions a model does not guess

- **Theorems, definitions, exercises:** Quarto's divs with an id (`::: {#thm-name}`, `#def-`, `#prp-`, `#lem-`, `#cor-`, `#exm-`, `#exr-`), a title as a `####` heading inside. Cite with `@thm-name`. Never number by hand.
- **What an item uses** (for the concept map) is a line of its own inside the item: `[@def-a @prp-b]{.uses}`. Only what the item really uses.
- **Blocks** are named for what they hold: `block-idea`, `block-tip`, `block-method`, `block-caution`, `block-aside`, `block-code`, `block-reading` (and `block-blue`, … for a color alone). `block-info`, `block-warning`, `block-success`, `block-danger`, `block-note` are retired and only warn. A definition or theorem is never a block.
- **Homework** starts with `# Homework 3 {.centered-title}`; the number in the title numbers its exercises. Each document needs a different title: the split PDFs are named after them. A document built with `--single` is named after its file.
- **Exams:** `::::: {.exam}` around it, `{.question points=10}` and `{.part points=3}` inside; `[GRADETABLE]` makes the table. See `exams/midterm-1.qmd`.
- **Solutions and anything for the instructor alone** go inside `:::: {.content-visible when-profile="instructor"}`. Never put a solution outside one unless told it may be public: the student website is the default build, and what is published stays findable. HTML comments (`<!-- … -->`) are left out of the website, the slides and the PDF by `mathkit` 0.19.4 or newer, but a comment is for notes about the source, not for solutions.
- **Macros:** the course's own go in `macros.tex` at the root, one per line, using only `\newcommand`, `\renewcommand` or `\providecommand` (with `[n]` arguments and at most one `[default]`). No `\def`, `\let`, `\ifdefined` or `\DeclareMathOperator`: the website's converter does not read them. To change one of mathkit's, `\renewcommand`. Use an existing macro before adding one (the list is `_extensions/claudiojacobo/mathkit/macros.tex`).
- **Math** must work in MathJax and in LaTeX: no packages beyond what mathkit loads, `aligned` rather than `gathered`, and the other rules under "Accessible PDF" in mathkit's README.

## Accessibility is part of the work

- Every image has alt text that says what it shows (`fig-alt="…"`), not "figure" or its caption again. Every iframe has a `title`.
- Figures are PNG or JPEG with an opaque background (a transparent one disappears in dark mode). A PDF figure appears only in the PDF.
- Color is never the only signal, and text keeps 4.5:1 contrast in light and in dark mode. Don't add colors in `styles.css` without checking both.
- Headings go in order (no jump from `##` to `####` outside a theorem's title), tables have header rows, and link text says where the link goes.

## Checking your work

| Command | What it builds |
| --- | --- |
| `./build.sh --preview` | the instructor's website, live |
| `./build.sh --preview --student` | what students see |
| `./build.sh --preview --render` | the same preview, after rendering the whole website (updates the concept map) |
| `./build.sh --single homework/hw-1.qmd` | that document alone as a PDF, in seconds, in `_single/instructor/` (add `--student`, `--tagged`) |
| `./build.sh` | the whole course as the instructor's PDF (and only that: it clears the website out of the folder, as every PDF-only build does) |
| `./build.sh --full` | website, PDF and slides |
| `./build.sh --accessible` | the student website with an axe-core report on each page |
| `./build.sh --tagged` | the whole course as a tagged (PDF/UA-2) PDF; slow |

- If you cannot run Quarto, say so. Do not report that something renders, passes or looks right unless you ran it and saw it.
- **One document's PDF comes from `--single`.** For a homework, exam, handout or the syllabus, `./build.sh --single FILE` is the first check and the copy
  to hand over: seconds, not minutes; its references into the notes are numbered from the sources, so no full build is needed first; `--student` leaves the solutions out and `--tagged` makes it PDF/UA-2. Don't run a full build, or reach for the split PDFs in `Exports/`, to get one document.
- `--single` is for documents with a title of their own. A notes chapter built alone loses its number (its items print as "Definition 0.0.1"): check notes in the preview and the full PDF.
- It does not replace a full build before publishing: the website and the course PDF are only as new as their last build.
- A change is not checked until it has been built in the format it affects: the website **and** the PDF for anything in the notes; `--student` for anything near a solution.
- Read the build's warnings. Quarto reports an unresolved `@reference`, a retired block name or a missing include as a warning and carries on.

## Mistakes that have been made (add to this list)

- A new page written but not listed in `_quarto.yml`: it silently isn't built.
- A detail changed in `_variables.yml` but not its twin in `_quarto.yml`.
- `\newcommand` for a name that already exists: the website is fine and the PDF build stops with "Command … already defined".
- Publishing after an instructor build. `./build.sh` builds the instructor's version into `_instructor/`; students' is `_site/`. `quarto publish --no-render` uploads `_site/` as it is, which may be old or empty: build with `./build.sh --full --student` first. **Not `--student` alone:** that builds only the PDF and clears the website out of `_site/`, so publishing then would replace the live site with a lone PDF.
- A solution "commented out" in HTML (`<!-- … -->`): it is missing from the instructor's copy too, and before `mathkit` 0.19.4, or in a format that isn't mathkit's, students can read it in the page's source. Put it in an instructor-only div.
- Activating `.venv` before running Quarto. It is only for the PDF splitter and has no Jupyter, so every `{python}` cell stops the build.
- A solution's figure reaching the student website from a hidden code cell: check the built `_site/` when a solution draws something.
- Treating `Exports/` as storage: every build replaces what it holds.
- Giving students a split PDF from `Exports/` as the accessible copy: splitting drops the tags. The tagged copy of one document is `./build.sh --single FILE --student --tagged`.
- Handing out a PDF from `_single/instructor/` by mistake: that folder's copies hold the solutions. Students' copies are in `_single/student/`.
- Using a feature of a newer mathkit before running `quarto update`.
- Leaving `./build.sh --preview` running and starting another build beside it.
- A `.uses` line directly above a list, with no blank line between: the list's first item is read as part of that paragraph, and what is indented under it becomes a code block. Leave a blank line after the `.uses` line there.
- The same id on two items (a copied listing or theorem): references to the second land on the first, and nothing warns.
- A linked PDF that isn't in the repository (`.gitignore` leaves out every `*.pdf`): the link is dead on any other machine, and nothing says so.
