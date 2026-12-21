# Contributing

First off, thank you for considering a contribution! Whether you're fixing a typo in the README, have advice on accessibility, or are a Quarto expert, your help is appreciated. Most of the machinery (filters, styles, macros) lives in the [mathkit extension](https://github.com/claudiojacobo/quarto-extensions); improvements to it are welcome there.

## How Can I Help?

### Share Your Ideas
If you have a workflow idea or a stylistic suggestion, start a thread in the **Discussions** tab.

### Report Bugs
If you encounter problems with the code, it's almost certainly my fault. Please open an **Issue**. Try to include:
* Your operating system.
* The specific command you ran.
* A small snippet of the `.qmd` file that caused the trouble.

### Test it where I can't
The template is tested on macOS with MacTeX. Linux should work; Windows (through WSL) and Quarto's TinyTeX are untested. If you use either, a report of what worked and what didn't, or a fix to the README or `build.sh`, would help everyone who comes after you.

### Improve the Logic
If you can improve my Lua filters or have ideas for `chopper.py` (which is currently on its way out), please feel free to open a pull request. Ensure contributions render correctly in both **HTML** and **PDF** formats. Please keep Lua filters documented with comments---some of us (including the maintainer!) are still learning! Be sure to test both student- and instructor-facing builds.
