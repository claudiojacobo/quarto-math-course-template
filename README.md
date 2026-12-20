# Quarto Math Course Template

A whole math course (lecture notes, homework, exams, handouts, syllabus) written once, as one [Quarto](https://quarto.org) book, and built into **a website and PDFs** from the same files. For courses built from it, see [Math 362](https://math362.cjgg.me/syllabus/main.html) ([here is the full course as a PDF](https://math362.cjgg.me/Math-362.pdf)) and [Math 120](https://math120.cjgg.me/syllabus/main.html) at Carleton College.

The formatting machinery lives in the [mathkit extension](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit), included in this repository under `_extensions/`. If you aren't interested in learning the details of this template and prefer to automate its usage with the help of an AI Assistant, you can read the [Quick start guide](#quick-start) and point the models at the `AGENTS.md` file.

## Why Quarto?

This template is designed to offer the following benefits:

+ **One source, two formats.** A website (light and dark mode) and a PDF of the whole course, with cross-references between *everything*: a homework problem can cite a theorem in the notes.
+ **Student and instructor versions**. Solutions, exams and other sensitive materials appear only in the instructor build.
+ **One PDF per document**. `./build.sh --single homework/hw-1.qmd` builds a homework, exam, handout or the syllabus as its own PDF without building the rest of the course: tagged for screen readers if you ask (`--tagged`), and with its references to the rest of the course still numbered.
+ **Exams that add themselves up**! Questions and parts carry points; the grade table and totals are generated.
+ **Shared math macros** designed for the web and the PDF, plus your own in `macros.tex`.
+ **Blocks and theorem environments** that look alike on the web and on paper.
+ **Accessibility**: Colors checked against WCAG AA, an [axe-core](https://github.com/dequelabs/axe-core) audit of the website, and an optional tagged PDF (PDF/UA-2) with MathML for screen readers.
+ **Copyable math** (thanks, Charlie!): Selecting rendered math on the website copies its LaTeX source.
+ **Slides** for lectures (reveal.js), with the same macros, blocks and theorems, built with the website and shown in its pages if you like.

## Ways to use this template

The sample is a full course, but is designed for modularity---keep what you need and delete the rest! Remember: A page that isn't listed in `_quarto.yml` isn't built. Here are some approaches you can take:

+ **A full course**. Notes as the book's chapters; homework, practice exams and the syllabus as its appendices; a public website for students and an instructor's build with the solutions and exams. This is the sample as it comes.
+ **Assignments and exams** (no notes). If your notes live elsewhere (or there are none), the book's only chapter can be the preface, with the homework, exams and syllabus as appendices. Remove `concepts.qmd` from `_quarto.yml`: the concept map draws from the notes, and nothing else needs it. `./build.sh --single homework/hw-1.qmd` still makes each document's PDF, tagged for accessibility if desired (`--tagged`).
+ **Notes, just for you**! Nothing is public unless you run `quarto publish`, or otherwise share the rendered materials. You can keep instructor's notes as the book, built only with `./build.sh --preview` and `./build.sh` (these would be only local, on your computer), and never make a website for anyone else. You should remove `site-url` from `_quarto.yml`, so that a document built alone names what it cites ("Proposition 2.1") without linking to a site that doesn't exist.
+ **PDFs only.** The website is optional in the same way: `./build.sh` and `./build.sh --single path/to/file` make the course PDF and each document's PDF, and the preview is then just where you read your work as you write.

## Quick start

### Make your copy

Click **Use this template** on GitHub and create a new repository. **Make it private, especially if it will hold exams or solutions**! Remember that anything in a public repository is public, even if the website doesn't show it. Then clone your new repository, i.e., copy it to your computer with `git clone` in a terminal, with your editor's *Clone Repository* command (e.g., VS Code), or with [GitHub Desktop](https://desktop.github.com).

### Install the tools

You need:

+ [Quarto](https://quarto.org/docs/get-started/) 1.8 or newer.
+ A TeX distribution with LuaLaTeX: [TeX Live](https://tug.org/texlive/) 2025 or newer (on macOS, MacTeX, a download of several gigabytes), which includes every package the PDF uses.
+ Python 3 (`build.sh` makes its own virtual environment and installs two small packages into it). On Debian or Ubuntu, also `python3-venv`.
+ A terminal with Bash: macOS and Linux have one.
+ If your PDF will have mermaid diagrams: Google Chrome or Microsoft Edge, which Quarto uses to draw them. If neither is installed, run `quarto install chrome-headless-shell`.

This is very easy on a Mac with [Homebrew](https://brew.sh). Simply run:

```bash
brew install --cask quarto
brew install --cask mactex-no-gui
brew install python
```

#### Where this is tested
This project was developed on macOS using VS Code. Linux should work the same way. Windows, through WSL, and Quarto's TinyTeX in place of TeX Live are untested; if you try either, reports and fixes are welcome (see [CONTRIBUTING.md](CONTRIBUTING.md)).

### Build it

Open the repository's folder in an editor that opens whole folders and has a terminal built in, such as [VS Code](https://code.visualstudio.com) with its [Quarto extension](https://marketplace.visualstudio.com/items?itemName=quarto.quarto) (*File → Open Folder…*, then *Terminal → New Terminal*) or [Positron](https://positron.posit.co). Then, in that terminal, render and spin up the website:

```bash
./build.sh --preview
```

The course opens in your browser, and every edit you save shows up there. The preview keeps running until you stop it with Ctrl+C in the terminal. After you've explored, stop the preview and render the PDF:

```bash
./build.sh
```

The first PDF build takes a while (LaTeX caches fonts on first use). The course PDF lands in `_instructor/`. 

Lastly, prepare one document as its own PDF, which is what you will hand out or upload:

```bash
./build.sh --single homework/hw-1.qmd
```

After a few seconds, this will drop `hw-1.pdf` in `_single/instructor/homework/`. If all three work, your setup is complete. The sample course's front page (`index.qmd`) walks through the day-to-day routine.

## Make it yours

Change these, in roughly the order listed:

| File | What to change |
| --- | --- |
| `_variables.yml` | Fill in the course name, subject and number (`Math`, `401`), term, your name and email, office hours, links, textbook, and your institution (its name and handbook, for the exams' honor pledge). The syllabus and exam headers, the preface and the slides' title slides read these. You can also change exports-directory, where a whole-course PDF build puts the PDFs it splits out. Splitting is the older way to get one PDF per document; --single is now preferred. |
| `_quarto.yml` | The `book` entry is a sort of table of contents. It's where we fill in the title, subtitle, course url, author, page footer, and the list of chapters (notes) and appendices (homework, practice exams, syllabus). This document tracks the public version of the book, i.e., the version that **students** see. |
| `_quarto-instructor.yml` | This is where we track supplementary documents only the **instructor** build includes (exams, handouts, the slides and their list). |
| `syllabus/` | Your policies (`main.qmd`), schedule (`_course-schedule.qmd`) and grading (`_grades-table.qmd`). Note that `_syllabus-header.qmd` lays out the course basics from `_variables.yml`. |
| `exams/_exam-header.qmd` | The instructions and honor pledge, included on every exam. |
| `index.qmd` | If you decide to post the course as a website, this is its front page. |
| `macros.tex` | Your own math macros (you can delete the sample `\Hsq`). |
| `references.bib` | Your references (cite them with `@key`). |
| `favicon.ico` (optional) | This is the little icon that shows up in the website tab. |
| `robots.txt` (optional) | This determines which (good-faith) crawlers may read the site. By default it asks the AI companies' crawlers it names to stay out (robots.txt is a request, not a lock); its comments say which is which. |
| `styles.css` (advanced) | Your own CSS on top of mathkit's theme (it holds one example: a darker link color, for better contrast). |

### Details that live in two places

This template strives for single sources of truth---you should only need to write things down *once*, so changing details does not require tracking down all the places they are used. Unfortunately, Quarto reads the book's settings in `_quarto.yml` as they are written, without `_variables.yml`, so a few details are tracked in two places. **When you change one, be sure to change the other:**

| Detail | In `_quarto.yml` | In `_variables.yml` |
| --- | --- | --- |
| The course's code and name | `book:` `title`, `subtitle` | `course:` `subject`, `number`, `name` |
| Your name | `book:` `author`, `page-footer` | `instructor:` `name` |
| The website's address | `book:` `site-url` | `materials:` `notes-url` |

Gradually replace the sample content in `notes/`, `homework/`, `exams/`, `handouts/` and `slides/` with your own material, making sure to update `_quarto.yml` and `_quarto-instructor.yml` along the way. Keep the files whose names start with an underscore (`_homework-header.qmd`, `_exam-header.qmd`, …), and read them to figure out what they do!---they are shared headers which other pages include, and you should edit them to reflect your course.

## Writing course materials

### Notes
Each chapter is a `.qmd` file in `notes/`, listed under `chapters:` in `_quarto.yml`. **A page that isn't listed there (or, for instructor-only documents, in `_quarto-instructor.yml`) isn't built at all!** Theorems, definitions and so on use Quarto's syntax, and can be cited anywhere in the course:

```markdown
::: {#thm-pythagoras}
#### Pythagorean Theorem
For a right triangle with legs $a, b$ and hypotenuse $c$, we have $a^2 + b^2 = c^2$.
:::
```

### Concept Map
`concepts.qmd` enables an optional (and very cool) feature which draws every definition, theorem, example, and so on, in the notes as a directed graph, with an arrow from A to B when B uses A. An item declares what it uses on a line of its own, as cross-references, which takes advantage of auto-completion in standard editors:

```markdown
::: {#cor-coherence-count}
[@def-hypersquare @prp-cube-faces]{.uses}
A hypersquare $\Hsq{n}$ satisfies exactly …
:::
```

The line doesn't appear on the page or in the PDF, and the map page itself is website-only. Exercises join the map when they are connected: give one a `.uses` line of its own (as Homework 1's second exercise has), or list it in an item's. `.no-map` keeps any item off the map. Render the whole site (`quarto render && quarto preview`) to update the map. Layouts, search, the List view and the rest are described under "Concept map" in mathkit's README.

**The map is optional**, and so are the `.uses` lines: without them the map still shows every item, just with no arrows between them. To leave the map out entirely, delete `concepts.qmd` and its line under `chapters:` in `_quarto.yml`. Any `.uses` lines you've written can stay; they never appear on the page or in the PDF.

### Homework
Each assignment is a file in `homework/` starting with `# Homework 3 {.centered-title}` (or any title with its number: `# Problem Set 3`, `# Worksheet B`), listed under `appendices:`. Its exercises (`::: {#exr-name} … :::`) are numbered 3.1, 3.2, … in the PDF. The number comes from the title, so `# Homework 1` for the first assignment starts at 1, and `# Homework A` gives letters, as the website has; see [the section on numbering](#why-homework-is-lettered-on-the-web-and-numbered-in-the-pdf) below.

### Exams and quizzes
Wrap the exam in `::::: {.exam}`, and give each question (and each part) its points; see `exams/midterm-1.qmd`:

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

### Instructor-only content

Anything inside

```markdown
:::: {.content-visible when-profile="instructor"}
… solutions, notes to yourself …
::::
```

appears only in the instructor build (see `homework/hw-0.qmd`). Content inside `when-format="html"` appears only on the website, such as the solutions in `exams/practice-1.qmd`, which keep the student PDF clean. They are `::: {.solution collapse="true"}`: closed until the reader opens them, with a click or from the keyboard (Quarto's collapsible callouts can't be reached by keyboard).

### Releasing solutions
Whatever is on the published website should be considered released: next year's students can find it, if only through web archives. To give students a homework's solutions once it is due, build it alone with `./build.sh --single homework/hw-3.qmd` and upload the PDF from `_single/instructor/homework/` to your course's page in your learning management system (Moodle, Canvas, …), where only your students see it. This holds that assignment with its solutions, and nothing else from the instructor build. Collapsed solutions on the website, like the practice exam's, are for material that may stay public.

### Blocks 
These are fun colored boxes, named for what they hold:

```markdown
::: {.block-idea}
::: {.block-header}
A title, which may contain $math$
:::
The content.
:::
```

The types are `idea` (a key idea, the intuition), `tip` (advice), `method` (a procedure, step by step), `caution` (a pitfall), `aside` (history, a connection, a look ahead), `code` and `reading`; for a syllabus or a homepage, `school`, `personal`, `research` and `current`; and, when only the color matters, `block-blue`, `block-pink`, … and `block-plain`. A definition or theorem belongs in a theorem environment instead (`#def-…`, `#thm-…`): numbered, cross-referenced, and on the concept map. The full list is in the mathkit README.

### Math macros
About a hundred macros come with mathkit (`\Rb` for ℝ, `\Abs{x}`, `\Norm{v}`, …; listed in its `macros.tex`). Add your own to `macros.tex` in this folder:

```latex
\newcommand{\Avg}[1]{\langle #1 \rangle}
```

Use `\renewcommand` to change one of mathkit's.

### Figures
An image with a caption, a label for cross-references and a description for screen readers (see `notes/polytopes.qmd`):

```markdown
![The unit 3-cube and the unit 4-cube.](figures/cubes.png){#fig-cubes fig-alt="Two line drawings: …"}
```

`@fig-cubes` then cites it. Use PNG or JPEG for figures that appear on the website and in the PDF, with an opaque background (a transparent PNG with black lines disappears in dark mode). A PDF figure appears only in the PDF, and `.gitignore` leaves every `*.pdf` out of the repository, so that built exams never reach it.

### More
Diagrams (mermaid, with colored node classes), code cells, and 3D plots with Sage are covered in the [mathkit README](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit). Diagrams in the PDF need Chrome or Edge (see [Install the tools](#install-the-tools)); Sage needs Sage.

## Slides

`slides/` holds the course's lecture slides: [reveal.js](https://revealjs.com) decks on mathkit's `mathkit-revealjs` format, with the same math macros, blocks and theorem environments as the notes. They go to the instructor's website only, unless you publish them (below). The sample, `slides/hypersquares.qmd`, is one lecture: a figure, a theorem used step by step, a table, speaker notes, a citation and links into the notes.

A **new deck** is a new `.qmd` file in `slides/`:

```markdown
---
title: "Curvature without derivatives"
subtitle: "What a hypersquare has instead"
author: "{{< var instructor.name >}}"
institute: "{{< var course.subject >}} {{< var course.number >}}: {{< var course.name >}}"
part: sec-hypersquares
date: 2026-04-08
---

## Each level-two heading starts a slide

Text and math, as in the notes: $\Hsq{n}$, $\Rb^n$.

. . .

Three dots on a line of their own wait for a click.

::: {.notes}
What to say. The speaker view (press `s`) shows it.
:::
```

`author` and `institute` (the title slide's line under the author, here the course) come from `_variables.yml`, as the syllabus's do; `part` and `date` place the deck in the list of slides (below). Leave out what you don't need.

While you write, preview the deck on its own: open it and use your editor's *Preview*, or run `quarto preview slides/lecture-7.qmd`; it reloads when you save. `./build.sh --preview` and `./build.sh --full` render every deck before the website, which serves each one at `slides/<name>.html`. `quarto render slides` renders the slides alone.

### How the slides fit the book
Quarto renders no slides inside a book, so `slides/` is a small Quarto project of its own, whose `slides/_quarto.yml` shares the course's pieces. `slides/_extensions` and `slides/_variables.yml` are links to the course's own, so updating mathkit updates the slides too and a deck reads the course's details (on Windows, git must be set to keep links); the course's `macros.tex` and `references.bib` are named there. Decks render in place, beside their sources (the rendered files aren't committed), and the instructor's website copies them in (`resources:` in `_quarto-instructor.yml`).

### Publishing slides to students
The students' website has no slides. To publish them, move those `resources:` lines from `_quarto-instructor.yml` to `_quarto.yml` (and `lectures.qmd`'s line too, for the list), and render the slides before publishing (`./build.sh --full --student` does). A published deck's speaker notes are public as well: anyone can press `s`. Link to a published deck from a page with `[the slides](slides/lecture-7.html){.site-link site-path="slides/lecture-7.html"}` (from a page in `notes/`, the link starts `../slides/`; `.site-link` gives the PDF the deck's full web address).

### A deck in a page
`{{< deck slides/hypersquares.qmd >}}` shows a deck inside a page: in a frame, named by the deck's title for screen readers, with a link to the deck on a page of its own. Click into the frame to use the deck's keys (<kbd>F</kbd> for full screen); a link in the deck to the notes opens in the whole window. The PDF gets nothing from it. `notes/hypersquare-geometry.qmd` shows its lecture this way, inside `:::: {.content-visible when-profile="instructor"}`, since only the instructor's website has the decks.

### The list of slides
`lectures.qmd` lists every deck in `slides/`, numbered in order, each title linked to its slides, with its subtitle and date (`{{< decks slides >}}`). Decks with a `date:` come first, in date order, then the rest by file name; files whose names start with `_` are left out. A deck's `part:` puts a heading over it and the decks after it with the same part, as the book's parts do, while the numbers run on: `part: sec-hypersquares` gives "Chapter 2: Hypersquare Geometry", linked to the notes, and any other text is the heading as written (`part: "Week 3"`). With notes kept lecture by lecture, where each heading would hold a lone "1.", `{{< decks slides numbered=false >}}` gives bullets instead. The page is listed in `_quarto-instructor.yml`, and `.web-only` in its title keeps it out of the PDF.

### Cross-references
Within a deck, `@thm-…`, `@eq-…`, `@fig-…` and `@tbl-…` work as in the notes, numbered within the deck (Theorem 1, Figure 1). A deck isn't part of the book, so it cites the notes by a link, with the number written by hand: `[Theorem 1.1](../notes/polytopes.html#thm-pythagoras)`. Check those numbers when the notes change. Such links work wherever the deck is served with the website: in `./build.sh --preview`, in a page that shows it, and once published. A deck's own preview (`quarto preview slides/…`) serves only `slides/`, so there they lead to "Not found".

### Accessible slides
The habits that matter most, all of them in the sample:

+ Every slide has a heading: a screen reader moves through a deck by its headings.
+ Every image has alt text (`fig-alt`, as in the notes): what it shows, for someone who can't see it. Say it aloud too, and put it in the speaker notes.
+ Color is never the only signal: the sample's figure tells its curves apart by line style and a legend, as well as color.
+ Every iframe (an applet, a 3D view) has a `title`.
+ Text that steps back uses `.fade-in-then-semi-out` or `.semi-fade-out`, which mathkit draws in a lighter color that still reads; your own opacity would not.

The browser's console (in Chrome, *View → Developer → JavaScript Console*) lists any image without alt text, iframe without a title and slide without a heading. The format's other defaults (reduced motion, dark slides, contrast) are under "Slides" in the [mathkit README](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit#slides).

### With no network
A deck loads its math (MathJax) from the web; the rest comes with the build. For a class without Wi-Fi:

+ The simplest: before class, add `?print-pdf` to the deck's address (`…/hypersquares.html?print-pdf`), open it in Chrome and print it to a PDF (landscape, no margins, background graphics on).
+ To present the deck itself, serve MathJax from the course. In the course's folder, download the following (about 20 MB):

  ```bash
  mkdir -p slides/vendor/mathjax-4.1.3/fonts/mathjax-newcm-font && cd slides/vendor
  curl -LO https://registry.npmjs.org/mathjax/-/mathjax-4.1.3.tgz
  curl -LO https://registry.npmjs.org/@mathjax/mathjax-newcm-font/-/mathjax-newcm-font-4.1.3.tgz
  tar -xzf mathjax-4.1.3.tgz --strip-components 1 -C mathjax-4.1.3
  tar -xzf mathjax-newcm-font-4.1.3.tgz --strip-components 1 -C mathjax-4.1.3/fonts/mathjax-newcm-font package/chtml.js package/chtml package/package.json
  rm *.tgz; cd ../..
  ```

  Then add `mathjax-url: vendor/mathjax-4.1.3/tex-chtml.js` and `mathjax-fonts: "[mathjax]/fonts"` to `slides/_quarto.yml`, and `- /slides/vendor/` to the slides' `resources:` (in `_quarto-instructor.yml`), and render again. Present from a server, not from a file opened by double-clicking: `quarto preview slides/lecture-7.qmd`, or the built website (`cd _instructor && python3 -m http.server 8000`, then `http://localhost:8000/slides/lecture-7.html`). Turn the Wi-Fi off and click through the whole deck once before class.

## Building and publishing

`build.sh` runs Quarto for you and prints the exact command it uses, in case you prefer to run Quarto directly. Day to day there are two commands: `--preview` while you write, and `--single FILE` for the PDF of the document you are about to hand out. The whole-course builds are for publishing.

| Command | What it does |
| --- | --- |
| `./build.sh --preview` | The instructor website, live-updating as you edit (add `--student` for the student one), with the slides rendered first. Your editor's own *Preview* button shows the student version |
| `./build.sh --single homework/hw-1.qmd` | That one document as its own PDF, in a few seconds, in `_single/instructor/` (with `--student`: `_single/student/`; with `--tagged`: tagged). The PDF to print, hand out or upload. See below |
| `./build.sh` | The whole course as the instructor's PDF, in `_instructor/` (and split into `Exports/instructor/`) |
| `./build.sh --student` | The whole course as the students' PDF, in `_site/` (and split into `Exports/student/`) |
| `./build.sh --full` | Website and PDF together, and the slides |
| `./build.sh --accessible` | The student website, live, with an axe-core accessibility report at the bottom of each page (nothing is printed in the terminal). A preview only: it doesn't combine with `--full` or `--tagged` |
| `./build.sh --tagged` | The whole course as an accessible (tagged) PDF; slow, so only when you need it. Alone it renders only the PDF, and clears the website out of the folder; add `--full` to build both |

### One document at a time
The course is a book, so `./build.sh` builds all of it, which for a full course takes minutes. While you write one homework or one exam, `./build.sh --single homework/hw-1.qmd` builds just that document: its own title, pages numbered from 1, its exercises numbered as in the book. References into the rest of the course still read "Proposition 1.1" (mathkit counts them from the other files' sources, as "One document at a time" in its README describes), and link to the item on the course's website. Without `--student` it is the instructor's copy, solutions included, and it goes to `_single/instructor/`; with it, to `_single/student/`.

With `--tagged` the document is a tagged PDF of its own. This is the accessible copy of a single homework or exam: the split PDFs in `Exports/` are not tagged (below).

Nothing here waits on a full build. The numbers are counted from the course's source files each time, so they are current even if the book was last built weeks ago (and if you have added a theorem since, the single PDF already has the new numbers, which the book's PDF gets at its next build). A page's code cells run only when that page has changed. The links go to the published website, so one to an item you haven't published yet won't work until you do.

The preview (`./build.sh --preview`) is still the way to write; this is for the PDF you are about to print or upload.

This is the recommended way to get one document's PDF. Compared with a copy split out of the course PDF (next), it needs no full build first, it can be tagged, and it keeps its references into the rest of the course.

### How the PDF is split
A whole-course PDF build also cuts the course PDF into one file per document. This is the older route, kept for when you want every document at once; for a single document, prefer `--single` (above), since a split PDF is never tagged and loses its links into the rest of the course.

Every document (a homework, an exam, a handout, the syllabus) starts with a title marked `{.centered-title}`; mathkit marks that page in the PDF, and `.scripts/chopper.py` cuts the course PDF at the marks. A document runs to the next one, or to the next chapter or part. Each file is named after its title, so give documents different titles. `Exports/` is output, not storage: every build replaces the files it makes, so copy elsewhere (or upload) what you want to keep. The instructor's and the students' copies go to separate folders, so you always know whether a homework's PDF holds its solutions, and a student build never replaces a solution key. Nothing else there is deleted (`exports-directory` may point into a folder of yours); the script lists any PDF a build didn't make. A split PDF keeps links to web pages and within the document; links to the rest of the course are dropped.

### Publishing the website
The student version is the default, so publishing never includes instructor material. With [Netlify](https://quarto.org/docs/publishing/netlify.html), for example:

```bash
quarto publish netlify
```

That renders the site again first, with the ordinary PDF. (If you publish slides to students, render them first: `quarto render slides`.) To offer students the tagged PDF instead, build both formats with it and publish what you built:

```bash
./build.sh --full --tagged --student
quarto publish netlify --no-render
```

See Quarto's [publishing guide](https://quarto.org/docs/publishing/) for other hosts.

## Accessibility

+ **Website:** `./build.sh --accessible` opens the student website with a report at the bottom of every page: the problems axe-core finds on it, each with the element it concerns (hover over one to highlight it). Look at each page, in light and in dark mode. Give every image alt text (`![Description of the image](picture.png)`, or `fig-alt` on a figure).
+ **PDF:** `./build.sh --tagged` makes a tagged PDF (PDF/UA-2) in which every formula carries MathML. Check it with [veraPDF](https://verapdf.org) using the PDF/UA-2 profile. Tagging has a few requirements on how math is written (for example, `aligned` rather than `gathered`); they are listed under *Accessible PDF* in the [mathkit README](https://github.com/claudiojacobo/quarto-extensions/tree/main/mathkit/_extensions/mathkit#accessible-pdf). For the accessible copy of one homework or exam, `./build.sh --single homework/hw-1.qmd --student --tagged` makes that document as a tagged PDF of its own. The split PDFs in `Exports/` are **not** tagged: splitting keeps the pages but not the tags.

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
+ **`--single` says the course's mathkit is too old:** it needs mathkit 0.19.2 or newer; update it (below).
+ **A `?@thm-…` in a PDF made with `--single`:** the item it names isn't in any file the book lists (a typo in the id, or a page missing from `_quarto.yml`). Quarto's warning in the terminal names it.
+ **"This PDF has no document marks"** when splitting: the course's mathkit is older than 0.17.1; update it (below) and build again.
+ **`Command \… already defined`:** a macro in `macros.tex` uses a name mathkit or LaTeX already has; use `\renewcommand`, or another name.
+ **The PDF build stalls on a page with a diagram:** Quarto draws diagrams with headless Chrome, which occasionally hangs. Stop the build (Ctrl-C) and run it again.

## What's in this repository

```
_quarto.yml               the book: chapters, appendices, formats          ← edit
_quarto-instructor.yml    instructor-only documents                        ← edit
_quarto-accessible.yml    profile for --accessible (axe-core audit)
_quarto-tagged.yml        profile for --tagged (accessible PDF)
_quarto-single.yml        profile for --single (one document as its own PDF)
_variables.yml            course details used in headers and the syllabus  ← edit
macros.tex                your math macros                                 ← edit
styles.css                your CSS, after mathkit's theme                  ← edit
index.qmd, references.qmd, references.bib
concepts.qmd              the concept map page (optional)
lectures.qmd              the list of slides (instructor's website only)
notes/  homework/  exams/  handouts/  syllabus/                            ← your course
slides/                   lecture slides, a Quarto project of their own    ← your course
build.sh                  builds, previews, splits PDFs
.scripts/chopper.py       splits the course PDF into one PDF per document
requirements.txt          the Python packages chopper.py needs
_extensions/              the mathkit extension (update, don't edit)
robots.txt  favicon.ico
```

Builds go to `_site/` (student), `_instructor/`, `_accessible/`, `_single/` and `Exports/` (`instructor/` and `student/`), none of which are committed; nor are the rendered decks beside their sources in `slides/`.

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
