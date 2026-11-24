# Quarto Math Course Template

A whole math course (lecture notes, homework, exams, handouts, syllabus) written once, as one [Quarto](https://quarto.org) book, and built into **a website and PDFs** from the same files. For a course built from it, see [Math 362](https://math362.cjgg.me/syllabus/main.html) at Carleton College and its [PDF](https://math362.cjgg.me/Math-362.pdf).

The formatting machinery lives in the [mathkit extension](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit), included in this repository under `_extensions/`, so this template holds only your course.

## What you get

+ **One source, two formats.** A website (light and dark mode) and a PDF of the whole course, with cross-references between everything: a homework problem can cite a theorem in the notes.
+ **Student and instructor versions.** Solutions, exams and other private material appear only in the instructor build.
+ **One PDF per document.** `build.sh` splits the course PDF into a PDF for each homework, exam, handout and the syllabus.
+ **Exams that add themselves up.** Questions and parts carry points; the grade table and totals are generated.
+ **Shared math macros** for the web and the PDF, plus your own in `macros.tex`.
+ **Blocks and theorem environments** that look alike on the web and on paper.
+ **Accessibility.** Colors checked against WCAG AA, an [axe-core](https://github.com/dequelabs/axe-core) audit of the website, and an optional tagged PDF (PDF/UA-2) with MathML for screen readers.
+ **Copyable math.** Selecting rendered math on the website copies its LaTeX source.

## Quick start

### 1. Make your copy

Click **Use this template** on GitHub and create a new repository. **Make it private if it will hold exams or solutions**: anything in a public repository is public, even if the website doesn't show it. Then clone your new repository, that is, copy it to your computer: with `git clone` in a terminal, with your editor's *Clone Repository* command (Positron and VS Code have one), or with [GitHub Desktop](https://desktop.github.com).

### 2. Install the tools

You need:

+ [Quarto](https://quarto.org/docs/get-started/) 1.8 or newer.
+ A TeX distribution with LuaLaTeX: [TeX Live](https://tug.org/texlive/) 2025 or newer (on macOS, MacTeX, a download of several gigabytes), which includes every package the PDF uses.
+ Python 3 (`build.sh` makes its own virtual environment and installs two small packages into it). On Debian or Ubuntu, also `python3-venv`.
+ A terminal with Bash: macOS and Linux have one.
+ Only if your PDF will have diagrams (mermaid): Google Chrome or Microsoft Edge, which Quarto uses to draw them. With neither installed, run `quarto install chrome-headless-shell` once. The sample course has no diagrams.

On a Mac with [Homebrew](https://brew.sh):

```bash
brew install --cask quarto
brew install --cask mactex-no-gui
brew install python
```

**Where this is tested:** macOS with MacTeX and VS Code. Linux should work the same way. Windows, through WSL, and Quarto's TinyTeX in place of TeX Live are untested; if you try either, reports and fixes are welcome (see [CONTRIBUTING.md](CONTRIBUTING.md)).

### 3. Build it

Open the repository's folder in an editor that opens whole folders and has a terminal built in, such as [Positron](https://positron.posit.co) or [VS Code](https://code.visualstudio.com) with its [Quarto extension](https://marketplace.visualstudio.com/items?itemName=quarto.quarto) (*File → Open Folder…*, then *Terminal → New Terminal*). Then, in that terminal, the website:

```bash
./build.sh --preview
```

The course opens in your browser, and every edit you save shows up there. The preview keeps running until you stop it with Ctrl+C in the terminal; stop it before the next command. Then the PDF:

```bash
./build.sh
```

The first PDF build takes a while (LaTeX caches fonts on first use). The course PDF lands in `_instructor/`, and one PDF per homework, exam, handout and the syllabus in `Exports/instructor/`, which opens when the build finishes. If both work, your setup is complete. The sample course's front page (`index.qmd`) walks through the day-to-day routine.

## Make it yours

Change these, in roughly this order:

| File | What to change |
| --- | --- |
| `_variables.yml` | Course name and number, term, your name and email (placeholders until you change them), office hours, links, textbook, and your institution (its name and handbook, for the exams' honor pledge). The syllabus and exam headers read these. Also `exports-directory`, where split PDFs go. |
| `_quarto.yml` | `book:` title, subtitle, course url, author, page footer, and the list of chapters (notes) and appendices (homework, practice exams, syllabus) that **students** see. |
| `_quarto-instructor.yml` | Documents only the **instructor** build includes (exams, handouts). |
| `syllabus/` | Your policies (`main.qmd`: the sample's are one college's), schedule (`_course-schedule.qmd`) and grading (`_grades-table.qmd`). `_syllabus-header.qmd` lays out the course basics from `_variables.yml`. |
| `exams/_exam-header.qmd` | The instructions and honor pledge on every exam: one college's wording, to make yours. |
| `index.qmd` | The website's front page. |
| `macros.tex` | Your own math macros (you can delete the sample `\Hsq`). |
| `references.bib` | Your references (cite them with `@key`). |
| `favicon.ico`, `robots.txt` | Your icon; which crawlers may read the site. By default it asks the AI companies' crawlers it names to stay out (robots.txt is a request, not a lock); its comments say which is which. |
| `styles.css` | Your own CSS on top of mathkit's theme (it holds one example: a darker link color, for better contrast). |

Gradually replace the sample content in `notes/`, `homework/`, `exams/` and `handouts/` with your own material, making sure to update `_quarto.yml` and `_quarto-instructor.yml` along the way. Keep the files whose names start with `_` (`_homework-header.qmd`, `_exam-header.qmd`, …), and read them: they are shared headers that other pages include, and what they print is yours to word.

## Writing course materials

**Notes.** Each chapter is a `.qmd` file in `notes/`, listed under `chapters:` in `_quarto.yml`. A page that isn't listed there (or, for instructor-only documents, in `_quarto-instructor.yml`) isn't built at all, with no warning. Theorems, definitions and so on use Quarto's syntax, and can be cited anywhere in the course:

```markdown
::: {#thm-pythagoras}
#### Pythagorean Theorem
For a right triangle with legs $a, b$ and hypotenuse $c$, we have $a^2 + b^2 = c^2$.
:::
```

**The concept map.** `concepts.qmd` enables an optional feature which draws every definition, theorem, example, and so on, in the notes as a directed graph, with an arrow from A to B when B uses A. An item declares what it uses on a line of its own, as cross-references, which takes advantage of auto-completion in standard editors:

```markdown
::: {#cor-coherence-count}
[@def-hypersquare @prp-cube-faces]{.uses}
A hypersquare $\Hsq{n}$ satisfies exactly …
:::
```

The line doesn't appear on the page or in the PDF, and the map page itself is website-only. Exercises join the map when they are connected: give one a `.uses` line of its own (as Homework 1's second exercise has), or list it in an item's. `.no-map` keeps any item off the map. Render the whole site (`quarto render && quarto preview`) to update the map. Layouts, search, the List view and the rest are described under "Concept map" in mathkit's README.

**The map is optional**, and so are the `.uses` lines: without them the map still shows every item, just with no arrows between them. To leave the map out entirely, delete `concepts.qmd` and its line under `chapters:` in `_quarto.yml`. Any `.uses` lines you've written can stay; they never appear on the page or in the PDF.

**Homework.** Each assignment is a file in `homework/` starting with `# Homework 3 {.centered-title}` (or any title with its number: `# Problem Set 3`, `# Worksheet B`), listed under `appendices:`. Its exercises (`::: {#exr-name} … :::`) are numbered 3.1, 3.2, … in the PDF. The number comes from the title, so `# Homework 1` for the first assignment starts at 1, and `# Homework A` gives letters, as the website has; see [the section on numbering](#why-homework-is-lettered-on-the-web-and-numbered-in-the-pdf) below.

**Exams and quizzes.** Wrap the exam in `::::: {.exam}`, and give each question (and each part) its points; see `exams/midterm-1.qmd`:

```markdown
::: {#prb-name .question points=10}
A question worth 10 points.
:::

:::: {#prb-other .question}
A question with parts:
::: {#prb-other-a .part points=3}
The first part.
:::
::::
```

The `[GRADETABLE]` line in `exams/_exam-header.qmd` becomes a table of questions and points, and `@prb-name` cites a question. `{.exam total=28}` overrides the total (for example, when students choose questions to skip).

**Instructor-only content.** Anything inside

```markdown
:::: {.content-visible when-profile="instructor"}
… solutions, notes to yourself …
::::
```

appears only in the instructor build (see `homework/hw-0.qmd`). Content inside `when-format="html"` appears only on the website, such as the solutions in `exams/practice-1.qmd`, which keep the student PDF clean. They are `::: {.solution collapse="true"}`: closed until the reader opens them, with a click or from the keyboard (Quarto's collapsible callouts can't be reached by keyboard).

**Releasing solutions.** Whatever is on the published website stays public: next year's students can find it, and so can web archives. To give students a homework's solutions once it is due, upload that homework's PDF from `Exports/instructor/` to your course's page in your learning management system (Moodle, Canvas, …), where only your students see it. It holds that assignment with its solutions, and nothing else from the instructor build; open the first one you upload to see for yourself. Collapsed solutions on the website, like the practice exam's, are for material that may stay public.

**Blocks.** Colored boxes, named for what they hold:

```markdown
::: {.block-idea}
::: {.block-header}
A title, which may contain $math$
:::
The content.
:::
```

The types are `idea` (a key idea, the intuition), `tip` (advice), `method` (a procedure, step by step), `caution` (a pitfall), `aside` (history, a connection, a look ahead), `code` and `reading`; for a syllabus or a homepage, `school`, `personal`, `research` and `current`; and, when only the color matters, `block-blue`, `block-pink`, … and `block-plain`. A definition or theorem belongs in a theorem environment instead (`#def-…`, `#thm-…`): numbered, cross-referenced, and on the concept map. The full list is in the mathkit README.

**Math macros.** About a hundred macros come with mathkit (`\Rb` for ℝ, `\Abs{x}`, `\Norm{v}`, …; listed in its `macros.tex`). Add your own to `macros.tex` in this folder:

```latex
\newcommand{\Avg}[1]{\langle #1 \rangle}
```

Use `\renewcommand` to change one of mathkit's.

**Figures.** An image with a caption, a label for cross-references and a description for screen readers (see `notes/polytopes.qmd`):

```markdown
![The unit 3-cube and the unit 4-cube.](figures/cubes.png){#fig-cubes fig-alt="Two line drawings: …"}
```

`@fig-cubes` then cites it. Use PNG or JPEG for figures that appear on the website and in the PDF, with an opaque background (a transparent PNG with black lines disappears in dark mode). A PDF figure appears only in the PDF, and `.gitignore` leaves every `*.pdf` out of the repository, so that built exams never reach it.

**More:** diagrams (mermaid, with colored node classes), code cells, and 3D plots with Sage are covered in the [mathkit README](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit). Diagrams in the PDF need Chrome or Edge (see [Install the tools](#2-install-the-tools)); Sage needs Sage.

## Building and publishing

`build.sh` runs Quarto for you and prints the exact command it uses, in case you prefer to run Quarto directly.

| Command | What it does |
| --- | --- |
| `./build.sh` | Instructor PDF in `_instructor/`, split into `Exports/instructor/` |
| `./build.sh --student` | Student PDF in `_site/`, split into `Exports/student/` |
| `./build.sh --preview` | The instructor website, live-updating as you edit (add `--student` for the student one). Your editor's own *Preview* button shows the student version |
| `./build.sh --full` | Website and PDF together |
| `./build.sh --accessible` | The student website, live, with an axe-core accessibility report at the bottom of each page (nothing is printed in the terminal). A preview only: it doesn't combine with `--full` or `--tagged` |
| `./build.sh --tagged` | The accessible (tagged) PDF; slow, so only when you need it. Alone it renders only the PDF, and clears the website out of the folder; add `--full` to build both |

**How the PDF is split.** Every document (a homework, an exam, a handout, the syllabus) starts with a title marked `{.centered-title}`; mathkit marks that page in the PDF, and `.scripts/chopper.py` cuts the course PDF at the marks. A document runs to the next one, or to the next chapter or part. Each file is named after its title, so give documents different titles. `Exports/` is output, not storage: every build replaces the files it makes, so copy elsewhere (or upload) what you want to keep. The instructor's and the students' copies go to separate folders, so you always know whether a homework's PDF holds its solutions, and a student build never replaces a solution key. Nothing else there is deleted (`exports-directory` may point into a folder of yours); the script lists any PDF a build didn't make. A split PDF keeps links to web pages and within the document; links to the rest of the course are dropped.

**Publishing the website.** The student version is the default, so publishing never includes instructor material. With [Netlify](https://quarto.org/docs/publishing/netlify.html), for example:

```bash
quarto publish netlify
```

That renders the site again first, with the ordinary PDF. To offer students the tagged PDF instead, build both formats with it and publish what you built:

```bash
./build.sh --full --tagged --student
quarto publish netlify --no-render
```

See Quarto's [publishing guide](https://quarto.org/docs/publishing/) for other hosts.

## Accessibility

+ **Website:** `./build.sh --accessible` opens the student website with a report at the bottom of every page: the problems axe-core finds on it, each with the element it concerns (hover over one to highlight it). Look at each page, in light and in dark mode. Give every image alt text (`![Description of the image](picture.png)`, or `fig-alt` on a figure).
+ **PDF:** `./build.sh --tagged` makes a tagged PDF (PDF/UA-2) in which every formula carries MathML. Check it with [veraPDF](https://verapdf.org) using the PDF/UA-2 profile. Tagging has a few requirements on how math is written (for example, `aligned` rather than `gathered`); they are listed under *Accessible PDF* in the [mathkit README](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit#accessible-pdf). The split PDFs in `Exports/` are **not** tagged: splitting keeps the pages but not the tags, so the accessible copy of any one document is the whole course PDF, whose bookmarks lead to it.

## Updating mathkit

```bash
quarto update claudiojacobo/quarto-extensions/mathkit
```

Then rebuild and commit the updated `_extensions/` folder. Quarto reads your pages during the update, so update **before** using anything a new version adds (such as a new file to include).

## Troubleshooting

+ **`Permission denied` running `build.sh`:** make it executable with `chmod +x build.sh`.
+ **`quarto: command not found`** (or `lualatex`) right after installing: close the terminal, or the editor, and open it again, so it finds the new programs.
+ **A Python error while `build.sh` installs packages:** delete the `.venv` folder and run it again. On Debian or Ubuntu, `python3-venv` must be installed.
+ **A LaTeX error naming a package:** update TeX Live (`sudo tlmgr update --self --all`).
+ **"This PDF has no document marks"** when splitting: the course's mathkit is older than 0.17.1; update it (below) and build again.
+ **`Command \… already defined`:** a macro in `macros.tex` uses a name mathkit or LaTeX already has; use `\renewcommand`, or another name.
+ **The PDF build stalls on a page with a diagram:** Quarto draws diagrams with headless Chrome, which occasionally hangs. Stop the build (Ctrl-C) and run it again.

## What's in this repository

```
_quarto.yml               the book: chapters, appendices, formats          ← edit
_quarto-instructor.yml    instructor-only documents                        ← edit
_quarto-accessible.yml    profile for --accessible (axe-core audit)
_quarto-tagged.yml        profile for --tagged (accessible PDF)
_variables.yml            course details used in headers and the syllabus  ← edit
macros.tex                your math macros                                 ← edit
styles.css                your CSS, after mathkit's theme                  ← edit
index.qmd, references.qmd, references.bib
concepts.qmd              the concept map page (optional)
notes/  homework/  exams/  handouts/  syllabus/                            ← your course
build.sh                  builds, previews, splits PDFs
.scripts/chopper.py       splits the course PDF into one PDF per document
requirements.txt          the Python packages chopper.py needs
_extensions/              the mathkit extension (update, don't edit)
robots.txt  favicon.ico
```

Builds go to `_site/` (student), `_instructor/`, `_accessible/` and `Exports/` (`instructor/` and `student/`), none of which are committed.

## Why homework is lettered on the web and numbered in the PDF

In a course built from this template ([Math 362](https://math362.cjgg.me)), assignments are due weekly and do not neatly align with sequential textbook chapters. Therefore, they are placed in the `appendices` block of the `_quarto.yml` file. Because of how Quarto handles appendices, the HTML versions of these assignments are automatically labeled alphabetically (e.g., Appendix A, Appendix B). However, in the PDF version of the course, we've chosen to label them numerically (e.g., Homework 0, Homework 1). This divergence is a deliberate design choice to maximize stability and cross-referencing compatibility within Quarto's underlying engine.

To bridge this gap, this template includes an `auto-numbering.lua` script. When you write `# Homework 0 {.centered-title}` or `# Homework A {.centered-title}` at the top of an assignment, the script automatically parses the identifier and labels the content within as "Exercise 0.1" or "Exercise A.1," respectively, for the PDF output (and, as indicated, centers the titles).

Short of restructuring the book so that assignments exist as standard chapters or subsections, you have three main options for utilizing this template:

1. **Use numerical labeling in PDFs:** Use numerical headers, trusting that students can mentally map 0 ↦ A, 1 ↦ B, and so on, between the PDF and HTML versions. Start wherever you like: title the first assignment `# Homework 1 {.centered-title}` and the map is 1 ↦ A.
2. **Use alphabetical labeling globally:** Title your headers alphabetically (e.g., `# Homework A {.centered-title}`) so the PDF and HTML outputs match: Exercise A.1 in both. (The website's title then reads "Appendix A — Homework A".)
3. **Disable numbering completely:** Use `# Homework 0 {.unnumbered .centered-title}` to eliminate numbering. **This will prevent you from cross-referencing homework problems** throughout the rest of your book.

While it is possible to force Quarto to visually strip or overwrite these alphabetical prefixes using complex Lua filters or Javascript, we intentionally avoid doing so here to prevent complications in the long-term maintenance of this project.

The syllabus is the one exception, since a syllabus with a letter would look odd. The line `body-classes: hide-appendix` in its front matter titles it "Syllabus" rather than "Appendix C — Syllabus" and drops its sections' numbers (mathkit rewrites the heading's text, so it is still the page's heading for screen readers). The line works on any appendix page, but the sidebar drops the letter only for pages whose address contains `syllabus`.

## Contributing and license

See [CONTRIBUTING.md](CONTRIBUTING.md). MIT licensed; see [LICENSE](LICENSE).
