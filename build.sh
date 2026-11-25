#!/usr/bin/env bash
set -e

# Run from the course's folder, wherever this is called from
cd "$(dirname "$0")"

# default build is instructor-facing ("closed") render to pdf
STUDENT=0
PREVIEW=0
ACCESSIBLE=0
TAGGED=0
FULL=0

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -p|--preview) PREVIEW=1 ;;
        -s|--student) STUDENT=1 ;;
        -t|--tagged) TAGGED=1 ;;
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
            echo "  -s, --student      Build/preview the student version (no solutions or exams)"
            echo "  -a, --accessible   Student preview with an accessibility report on each page"
            echo "  -t, --tagged       Accessible (tagged, PDF/UA-2) PDF; slow, see _quarto-tagged.yml"
            echo "  -f, --full         Render both HTML and PDF formats (non-preview), and the slides"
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

echo "🚀 Starting build..."
# A virtual environment for chopper.py's two packages. (Re)create it when it is
# missing or its Python no longer runs (e.g. after Homebrew upgrades Python,
# which removes the version the environment was made with).
if ! .venv/bin/python -c "" >/dev/null 2>&1; then
    echo "📦 Creating the Python environment (.venv)..."
    rm -rf .venv
    python3 -m venv .venv
fi

echo "🔧 Activating virtual environment..."
source .venv/bin/activate

echo "🔍 Checking dependencies..."
python -m pip install --quiet -r requirements.txt

# The slides (slides/, a Quarto project of its own: see slides/_quarto.yml)
# render in place before the website, which copies them in. A PDF alone has
# no slides, so it skips them.
if [[ ( $PREVIEW -eq 1 || $FULL -eq 1 ) && -f slides/_quarto.yml ]] && compgen -G "slides/*.qmd" > /dev/null; then
    echo "🎞️ Rendering the slides: 'quarto render slides'"
    quarto render slides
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
if [[ ${#PROFILES[@]} -gt 0 ]]; then
    Q_CMD+=(--profile "$(IFS=,; echo "${PROFILES[*]}")")
fi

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
    python3 .scripts/chopper.py "$CHOP_DIR" --build "$BUILD"
fi

echo "✅ Build complete."