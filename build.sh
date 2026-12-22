#!/usr/bin/env bash
set -e

# Run from the course's folder, wherever this is called from
cd "$(dirname "$0")"

# Pages with {sage} cells need Sage's own Python (it has Jupyter and Sage's
# kernel). If this course has such a cell and the shell hasn't chosen a Python
# (QUARTO_PYTHON), use Sage's. A course with only {python} cells is left alone:
# Quarto finds the Python for those itself.
if [[ -z "${QUARTO_PYTHON:-}" ]] && command -v sage > /dev/null 2>&1 &&
    find . \( -path './_*' -o -path './.*' \) -prune -o -name '*.qmd' \
        -exec grep -lE '^[[:space:]]*```+[[:space:]]*\{sage' {} + | grep -q .; then
    QUARTO_PYTHON="$(sage -python -c 'import sys; print(sys.executable)' 2> /dev/null || true)"
    if [[ -n "$QUARTO_PYTHON" ]]; then export QUARTO_PYTHON; else unset QUARTO_PYTHON; fi
fi

# default build is instructor-facing ("closed") render to pdf
STUDENT=0
PREVIEW=0
ACCESSIBLE=0
TAGGED=0
FULL=0
RENDER=0
SINGLE=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -p|--preview) PREVIEW=1 ;;
        -s|--student) STUDENT=1 ;;
        -t|--tagged) TAGGED=1 ;;
        -r|--render) RENDER=1 ;;
        -1|--single)
            if [[ -z "${2:-}" || "$2" == -* ]]; then
                echo "❌ --single needs a document: ./build.sh --single homework/hw-1.qmd (or: --single all)"
                exit 1
            fi
            SINGLE="$2"
            shift
            ;;
        -f|--full)
            PREVIEW=0
            FULL=1
            ;;
        -a|--accessible)
            PREVIEW=1
            STUDENT=1
            FULL=0
            ACCESSIBLE=1
            ;;
        -h|--help)
            echo "Usage: ./build.sh [options]"
            echo "Options:"
            echo "  -p, --preview      Preview (with live edits) instead of PDF build; renders the slides first"
            echo "  -r, --render       With --preview: render the whole website first, so that pages drawn from"
            echo "                     every other page (the concept map) are up to date"
            echo "  -s, --student      Build/preview the student version (no solutions or exams)"
            echo "  -a, --accessible   Student preview with an accessibility report on each page"
            echo "  -t, --tagged       Accessible (tagged, PDF/UA-2) PDF; slow, see _quarto-tagged.yml"
            echo "  -f, --full         Render both HTML and PDF formats (non-preview), and the slides"
            echo "  -1, --single FILE  One document (a homework, an exam, …) as its own PDF, in seconds;"
            echo "                     with --student and --tagged as for the whole course"
            echo "      --single all   Every homework, exam, handout and the syllabus, each as its own PDF"
            echo "  -h, --help         Show this help message"
            exit 0
            ;;
        *)
            echo "❌ Unknown parameter passed: $1"
            echo "Use -h or --help for usage."
            exit 1
            ;;
    esac
    shift
done

if [[ $ACCESSIBLE -eq 1 && ( $FULL -eq 1 || $TAGGED -eq 1 || $PREVIEW -eq 0 ) ]]; then
    echo "❌ --accessible is a preview of the website: build PDFs with another command."
    exit 1
fi

if [[ $RENDER -eq 1 && $PREVIEW -eq 0 ]]; then
    echo "❌ --render goes with --preview: ./build.sh --preview --render"
    exit 1
fi

# One document as its own PDF (the `single` profile, _quarto-single.yml), not
# the whole book: no splitting, so no Python environment either. The
# instructor's and the students' copies go to separate folders, so that a
# homework's PDF with its solutions is never mistaken for the one without.
# --use-freezer: code cells (Sage) are not run again unless the document changed;
# without it Quarto runs them at every build of a single file, whatever `freeze` says.
# `--single all` does this for every document the book lists as an appendix
# (homework, exams, handouts, the syllabus): slower than one build of the
# course's PDF and its splitting, but each PDF keeps its references into the
# rest of the course and, with --tagged, is a tagged PDF of its own.

# The documents under `appendices:` in a project file, one path per line.
appendix_documents() {
    [[ -f "$1" ]] || return 0
    awk '
        /^[[:space:]]*#/ { next }
        /^[[:space:]]*appendices:/ { indent = match($0, /[^ ]/); on = 1; next }
        on {
            current = match($0, /[^ ]/)
            if (current && current <= indent) { on = 0; next }
            if (match($0, /[A-Za-z0-9_.\/-]+\.qmd/)) print substr($0, RSTART, RLENGTH)
        }
    ' "$1"
}

if [[ -n "$SINGLE" ]]; then
    if [[ $PREVIEW -eq 1 || $FULL -eq 1 ]]; then
        echo "❌ --single builds PDFs: use it alone, or with --student and --tagged."
        exit 1
    fi
    # The references into the rest of the course are written by the extension's
    # single-refs.lua (mathkit 0.19.2 or newer). Without it they would print as "?@thm-…".
    if [[ ! -f _extensions/claudiojacobo/mathkit/single-refs.lua ]]; then
        echo "❌ This course's mathkit is too old for --single. Update it, then try again:"
        echo "   quarto update claudiojacobo/quarto-extensions/mathkit"
        exit 1
    fi
    PROFILES=(single)
    BUILD="student"
    if [[ $STUDENT -eq 0 ]]; then
        PROFILES+=(instructor)
        BUILD="instructor"
    fi
    if [[ $TAGGED -eq 1 ]]; then
        PROFILES+=(tagged)
    fi
    PROFILE_LIST="$(IFS=,; echo "${PROFILES[*]}")"

    if [[ "$SINGLE" != "all" ]]; then
        if [[ ! -f "$SINGLE" ]]; then
            echo "❌ No such file: $SINGLE (give the document's path, like homework/hw-1.qmd, or: all)"
            exit 1
        fi
        Q_CMD=(quarto render "$SINGLE" --to mathkit-pdf --profile "$PROFILE_LIST" --output-dir "_single/$BUILD" --use-freezer)
        echo "⚙️ Executing: '${Q_CMD[*]}'"
        "${Q_CMD[@]}"
        echo "✅ ${SINGLE%.qmd}.pdf is in _single/$BUILD/ (the $BUILD's copy)."
        exit 0
    fi

    # Every document: the book's appendices, and for the instructor's copy
    # those that only _quarto-instructor.yml lists (the exams, the handouts).
    DOCUMENTS=()
    while IFS= read -r doc; do DOCUMENTS+=("$doc"); done < <(
        appendix_documents _quarto.yml
        if [[ $STUDENT -eq 0 ]]; then appendix_documents _quarto-instructor.yml; fi
    )
    if [[ ${#DOCUMENTS[@]} -eq 0 ]]; then
        echo "❌ No documents found under appendices: in _quarto.yml."
        exit 1
    fi
    echo "📚 Building ${#DOCUMENTS[@]} documents alone, into _single/$BUILD/ (the $BUILD's copies)..."
    FAILED=()
    COUNT=0
    SKIPPED=0
    for doc in "${DOCUMENTS[@]}"; do
        COUNT=$((COUNT + 1))
        if [[ ! -f "$doc" ]]; then
            echo "⚠️ [$COUNT/${#DOCUMENTS[@]}] $doc is listed but does not exist."
            FAILED+=("$doc")
            continue
        fi
        # A page for the website only (.web-only in its title: the list of
        # slides) has no PDF to build.
        if grep -m1 '^# ' "$doc" | grep -q '\.web-only'; then
            echo "⏭️ [$COUNT/${#DOCUMENTS[@]}] $doc is for the website only: skipped."
            SKIPPED=$((SKIPPED + 1))
            continue
        fi
        echo "⚙️ [$COUNT/${#DOCUMENTS[@]}] $doc"
        if ! quarto render "$doc" --to mathkit-pdf --profile "$PROFILE_LIST" --output-dir "_single/$BUILD" --use-freezer --quiet; then
            FAILED+=("$doc")
        fi
    done
    if [[ ${#FAILED[@]} -gt 0 ]]; then
        echo "❌ ${#FAILED[@]} of ${#DOCUMENTS[@]} did not build:"
        printf '   %s\n' "${FAILED[@]}"
        echo "   Build one alone to see why: ./build.sh --single ${FAILED[0]}"
        exit 1
    fi
    echo "✅ $((${#DOCUMENTS[@]} - SKIPPED)) PDFs are in _single/$BUILD/ (the $BUILD's copies)."
    exit 0
fi

echo "🚀 Starting build..."
# A virtual environment for the two packages of chopper.py, which splits the
# PDF (at the end); a preview doesn't need it. It is made before the build, so
# that a problem with it shows now and not after minutes of LaTeX. (Re)create
# it when it is missing or its Python no longer runs (e.g. after Homebrew
# upgrades Python, which removes the version the environment was made with).
# Never activate it: Quarto would then run the course's {python} cells with
# this environment's Python, which has no Jupyter, and stop.
if [[ $PREVIEW -eq 0 ]]; then
    if ! .venv/bin/python -c "" >/dev/null 2>&1; then
        echo "📦 Creating the Python environment for the PDF splitter (.venv)..."
        rm -rf .venv
        python3 -m venv .venv
    fi
    echo "🔍 Checking the PDF splitter's packages..."
    .venv/bin/python -m pip install --quiet --disable-pip-version-check -r requirements.txt
fi

# The slides (slides/, a Quarto project of its own: see slides/_quarto.yml)
# render in place before the website, which copies them in. A PDF alone has
# no slides, so it skips them.
if [[ ( $PREVIEW -eq 1 || $FULL -eq 1 ) && -f slides/_quarto.yml ]] && compgen -G "slides/*.qmd" > /dev/null; then
    echo "🎞️ Rendering the slides: 'quarto render slides'"
    quarto render slides
fi

# Quarto takes one --profile option, with several profiles separated by commas
PROFILES=()
if [[ $STUDENT -eq 0 ]]; then
    PROFILES+=(instructor)
fi
if [[ $ACCESSIBLE -eq 1 ]]; then
    PROFILES+=(accessible)
fi
if [[ $TAGGED -eq 1 ]]; then
    PROFILES+=(tagged)
fi
PROFILE_ARGS=()
if [[ ${#PROFILES[@]} -gt 0 ]]; then
    PROFILE_ARGS=(--profile "$(IFS=,; echo "${PROFILES[*]}")")
fi

# --preview --render: the whole website rendered before the preview starts.
# A preview renders a page again when it is saved, and only that page, so the
# concept map (drawn from every page's .uses lines) goes stale until the
# whole site is rendered. The website only: no PDF, so this takes seconds (and
# an earlier build's PDF goes: Quarto empties the folder at each whole render).
if [[ $RENDER -eq 1 ]]; then
    R_CMD=(quarto render --to mathkit-html ${PROFILE_ARGS[@]+"${PROFILE_ARGS[@]}"})
    echo "⚙️ Executing: '${R_CMD[*]}'"
    "${R_CMD[@]}"
fi

# Build the Quarto command dynamically
Q_CMD=(quarto)

if [[ $PREVIEW -eq 1 ]]; then
    Q_CMD+=(preview)
else
    Q_CMD+=(render)
    if [[ $FULL -eq 0 ]]; then
        Q_CMD+=(--to mathkit-pdf)
    fi
fi
Q_CMD+=(${PROFILE_ARGS[@]+"${PROFILE_ARGS[@]}"})

echo "⚙️ Executing: '${Q_CMD[*]}'"
"${Q_CMD[@]}"

if [[ $PREVIEW -eq 0 ]]; then
    if [[ $STUDENT -eq 1 ]]; then
        CHOP_DIR="_site"
        BUILD="student"
    else
        CHOP_DIR="_instructor"
        BUILD="instructor"
    fi

    echo "🪓 Splitting the PDF in $CHOP_DIR into one PDF per document..."
    .venv/bin/python .scripts/chopper.py "$CHOP_DIR" --build "$BUILD"

    # Quarto empties the build folder at each whole render, so after a build of
    # the PDF alone the folder has no website: not something to publish as it is.
    if [[ $FULL -eq 0 ]]; then
        echo "ℹ️ $CHOP_DIR/ now holds the PDF only, without the website. To build both, add --full."
    fi
fi

echo "✅ Build complete."
