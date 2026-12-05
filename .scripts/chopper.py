"""chopper.py: split the course's PDF into one PDF per document.

Quarto builds the whole course as one PDF. Every document in it (a homework,
an exam, a handout, the syllabus) starts with a title marked
`{.centered-title}`, and mathkit (0.17.1 or later) leaves a mark on that
title's page, a named destination `mathkit-doc.1`, `mathkit-doc.2`, … This
script cuts the PDF at those marks. The notes have none, so they are not
split off (they are published as a whole). build.sh runs it after every PDF
build:

    python3 .scripts/chopper.py _instructor     # the instructor build
    python3 .scripts/chopper.py _site           # the student build

A document runs from its mark to the page before the next mark, or before
the next chapter or part, or to the end of the PDF. Its file is named after
its bookmark in the course PDF (its title: "Homework 3.pdf"), and saved in a
folder for its build: `instructor/` or `student/`, inside the folder named by
`exports-directory` in _variables.yml (default: Exports/). So a student copy
never replaces a solution key, nor the other way around. Nothing is deleted:
PDFs left in the folder from an earlier build are listed at the end.

A split PDF keeps links to web pages and links within the document; links to
the rest of the course are dropped (their targets are not in the file). It is
not tagged, even when the course PDF is (./build.sh --tagged): the accessible
copy of any document is the course PDF itself.

Options:
    --build instructor|student   the folder's name (default: from the build
                                 folder, _site → student, otherwise instructor)
    --no-open                    don't open the folder at the end
"""
import logging
import os
import re
import subprocess
import sys
from pathlib import Path

import yaml
from pypdf import PdfReader, PdfWriter

MARK = re.compile(r"^mathkit-doc\.(\d+)$")
# Characters a file name can't hold on macOS, Windows or Linux
UNSAFE = re.compile(r'[/\\:*?"<>|\x00-\x1f\x7f]')


def fail(message):
    print(f"❌ {message}")
    sys.exit(1)


def parse_arguments(argv):
    build_dir, build, open_folder = None, None, True
    args = iter(argv)
    for a in args:
        if a == "--build":
            build = next(args, None)
            if build not in ("instructor", "student"):
                fail("--build takes instructor or student.")
        elif a == "--no-open":
            open_folder = False
        elif a.startswith("-"):
            fail(f"Unknown option {a}. See the top of .scripts/chopper.py.")
        elif build_dir is None:
            build_dir = Path(a)
        else:
            fail(f"One build folder at a time (got {build_dir} and {a}).")
    if build_dir is None:
        build_dir = Path("_instructor")
    if build is None:
        build = "student" if build_dir.name == "_site" else "instructor"
    return build_dir, build, open_folder


def exports_directory():
    try:
        with open("_variables.yml", "r", encoding="utf-8") as f:
            config = yaml.safe_load(f) or {}
    except FileNotFoundError:
        fail("No _variables.yml here: run this from the course's folder (build.sh does).")
    return Path(os.path.expanduser(config.get("exports-directory") or "./Exports"))


def document_marks(reader):
    """The first page (index) of every document, in order."""
    starts = set()
    for name, dest in reader.named_destinations.items():
        if MARK.match(str(name)):
            page = reader.get_destination_page_number(dest)
            if page is not None and page >= 0:
                starts.add(page)
    return sorted(starts)


def course_pdf(build_dir):
    """The course PDF: the newest PDF in the build folder that has document marks."""
    pdfs = sorted(build_dir.glob("*.pdf"), key=lambda p: p.stat().st_mtime, reverse=True)
    if not pdfs:
        fail(f"No PDF in {build_dir}/. Build it first (./build.sh).")
    for pdf in pdfs:
        reader = PdfReader(pdf)
        marks = document_marks(reader)
        if marks:
            if len(pdfs) > 1:
                print(f"⚠️  {len(pdfs)} PDFs in {build_dir}/; splitting {pdf.name}, the newest with document marks.")
            return pdf, reader, marks
    fail(f"{'This PDF has' if len(pdfs) == 1 else 'No PDF here has'} no document marks. They come with mathkit 0.17.1 or later:\n"
         "   quarto update claudiojacobo/quarto-extensions/mathkit\n"
         "then build again. (A document is a page whose title has {.centered-title}.)")


def bookmarks(reader):
    """Every bookmark in the PDF, as (title, page index, depth), depth 1 the top."""
    out = []

    def walk(items, depth):
        for item in items:
            if isinstance(item, list):
                walk(item, depth + 1)
            else:
                try:
                    page = reader.get_destination_page_number(item)
                except Exception:
                    continue
                if page is not None and page >= 0:
                    out.append((str(item.title).strip(), page, depth))

    walk(reader.outline, 1)
    return out


def documents(reader, marks):
    """The documents, as (title, first page index, end page index), in order."""
    marks_after = marks[1:] + [len(reader.pages)]
    marks_list = bookmarks(reader)
    docs = []
    for n, (first, next_mark) in enumerate(zip(marks, marks_after), start=1):
        here = [b for b in marks_list if b[1] == first]
        if here:
            title, _, depth = min(here, key=lambda b: b[2])
            # Ends before the next bookmark at this depth or above (a chapter, a part)
            later = [b[1] for b in marks_list if b[1] > first and b[2] <= depth]
            end = min([next_mark] + later)
        else:
            title, end = f"Document {n}", next_mark
        docs.append((title, first, end))
    return docs


def file_name(title, n):
    name = UNSAFE.sub("", title)
    name = re.sub(r"\s+", " ", name).strip(" .")
    return name or f"Document {n}"


def untag_links(reader, first, end):
    """In a tagged PDF every link within the course also points into the PDF's
    structure tree (a structure destination, /SD, beside the ordinary one).
    Copying a page copies what its links point to, so one such link brought
    the whole course's tree along: each document came out the size of the
    course (24 MB for a four-page homework) and took seconds to write. The
    split PDFs are not tagged, so the pointer goes and the link keeps its
    ordinary destination. Only the copy in memory changes, not the course PDF.
    """
    for page in reader.pages[first:end]:
        for annotation in page.get("/Annots") or []:
            action = annotation.get_object().get("/A")
            if action is not None:
                action.get_object().pop("/SD", None)


def open_directory(folder):
    try:
        if sys.platform == "darwin":
            subprocess.run(["open", str(folder)])
        elif sys.platform == "win32":
            os.startfile(str(folder))
        else:
            subprocess.run(["xdg-open", str(folder)])
    except Exception as e:
        print(f"⚠️  Could not open {folder}: {e}")


def main():
    build_dir, build, open_folder = parse_arguments(sys.argv[1:])
    out_dir = exports_directory() / build
    # pypdf reports every link it drops (those into the rest of the course)
    logging.getLogger("pypdf").setLevel(logging.ERROR)

    master, reader, marks = course_pdf(build_dir)
    docs = documents(reader, marks)
    print(f"📖 {master}: {len(docs)} document{'' if len(docs) == 1 else 's'}, into {out_dir}/")
    out_dir.mkdir(parents=True, exist_ok=True)

    written, taken = [], set()
    for n, (title, first, end) in enumerate(docs, start=1):
        name = base = file_name(title, n)
        k = 1
        while name.casefold() in taken:  # macOS and Windows don't tell "A" from "a"
            k += 1
            name = f"{base} ({k})"
        if k > 1:
            print(f"⚠️  Another document is titled \"{title}\"; this one is saved as \"{name}.pdf\".")
        taken.add(name.casefold())
        writer = PdfWriter()
        untag_links(reader, first, end)
        writer.append(reader, pages=(first, end), import_outline=False)
        writer.add_metadata({"/Title": title})
        path = out_dir / f"{name}.pdf"
        with open(path, "wb") as f:
            writer.write(f)
        written.append(path.name)
        pages = f"page {first + 1}" if end - first == 1 else f"pages {first + 1}–{end}"
        print(f"  📄 {path.name} ({pages})")

    left = sorted(p.name for p in out_dir.glob("*.pdf") if p.name not in written)
    if left:
        print(f"ℹ️  Also in {out_dir}/, from an earlier build (delete any that are stale):")
        for name in left:
            print(f"     {name}")
    if open_folder:
        open_directory(out_dir)


if __name__ == "__main__":
    main()
