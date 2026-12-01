# Sumit Paper Tool

**One-click typesetting of Hindi maths MCQ papers in Adobe PageMaker 7.0.**

Write your questions, options, answers and explanations in a plain text file. The tool converts the Hindi text to **Kruti Dev 010**, builds every equation in **MathType**, inserts figures, and types the whole paper into **PageMaker** as an A4, two-column layout.

![Sumit Paper Tool main window](docs/screenshots/1-tool-window.png)

---

## Why

Typesetting a Hindi maths paper in PageMaker usually means three slow, manual jobs: typing in Kruti Dev, building each equation in MathType one by one, and placing every equation in the right spot. Sumit Paper Tool automates all three.

| You write | The tool produces |
|---|---|
| Hindi in **Unicode** (Google Input Tools / Windows Hindi keyboard) | **Kruti Dev 010** text |
| Equations in **LaTeX**, e.g. `\frac{1}{2}` | **MathType** equations, placed inline |
| `[आकृति 1]` in the text | The figure `Diagrams\fig01.emf` |
| The correct option after the last option, e.g. `(C)` | The correct answer in **bold** |

## Features

- Unicode Hindi → Kruti Dev 010 conversion
- LaTeX → MathType equations (`.wmf`), placed automatically in PageMaker
- Figure insertion from EMF files
- Input validation with line-numbered error messages
- Equation preview sheet (`eq-check.png`) before anything touches PageMaker
- New A4 two-column publication, or append to the open publication (a backup is made first)
- One-step setup with a Desktop shortcut and a check for required software

---

## How it works

```
 paper.txt + eq.txt  ──►  1. Equations check  ──►  2. Type into PageMaker  ──►  .pmd ready
 (edit in Notepad)        (catch mistakes here)     (1–2 minutes, automatic)
```

### 1. Write the questions in `paper.txt`

Each line is one item. The prefix says what the line is, and fields are separated by `|`.

![Example paper.txt](docs/screenshots/2-paper-txt.png)

| Prefix | Meaning | Example |
|---|---|---|
| `H\|` | Heading (bold) | `H\|डेमो पेपर - गणित` |
| `Q\|` | Question: number and text | `Q\|1.\|भिन्नों [e01] और [e02] का योग है :` |
| `O\|` | Two options; an extra last field = correct answer | `O\|(C) 1\|(D) [e05]\|(A)` |
| `V\|` | Explanation line ("व्याख्या :" is added to the first one) | `V\|[e06]` |
| `X\|` | Line indented like an option (figure, rest of the question) | `X\|[आकृति 1]` |
| `B\|` | Blank line (after each question) | `B\|` |

Inside the text: `x^{2}` = superscript, `f_{i}` = subscript, `[e07]` = equation 7, `[आकृति 3]` = figure 3.

### 2. Write the equations in `eq.txt` (LaTeX)

![Example eq.txt](docs/screenshots/3-eq-txt.png)

Supported: `\frac{}{}`, `\sqrt{}`, `x^{2}`, `x_{1}`, `\overline{}`, `\times`, `\div`, `\Rightarrow`, `\le`, `\ge`, `\pm`, `\pi`, `\theta`, `\angle`, `\text{}` and more. See [FORMAT-HELP.txt](FORMAT-HELP.txt) for the full list.

### 3. Click "1. Equations check"

The tool renders every equation onto one preview image (`eq-check.png`). Check it here, before typesetting, because this is the easiest place to catch mistakes.

<img src="docs/screenshots/4-eq-check.png" alt="Equation preview sheet" width="260">

### 4. Click "2. PageMaker mein type karo" (Type into PageMaker)

The tool then:

1. Validates `paper.txt` and reports any errors with line numbers.
2. Builds every equation as a MathType file (`Equations\e01.wmf` …).
3. Generates a Kruti Dev RTF of the paper.
4. Creates a new A4 two-column publication in PageMaker, or adds a page to the open one after backing it up, and places the text.
5. Replaces each `[eNN]` marker with its MathType equation and saves the file.

> While equations are being inserted, don't use the mouse or keyboard (about 1 second per equation), and don't open other files in PageMaker.

---

## Requirements

- Windows with PowerShell 5.1 (included with Windows)
- Adobe PageMaker 7.0
- MathType 5.x
- Kruti Dev 010 font

## Installation

1. Download the repository (**Code → Download ZIP**) and choose **Extract All**. Don't run it from inside the ZIP.
2. Double-click `Setup.bat`. It:
   - creates a **Sumit Paper Tool** shortcut on the Desktop, and
   - reports whether PageMaker, MathType and Kruti Dev were found.
3. To try it, open the shortcut, click **Demo**, then **2. PageMaker mein type karo**. The demo paper has 4 questions, 9 equations and 1 figure.

For your own paper, click **Naya** (New), fill in `paper.txt` and `eq.txt`, then click **1.** and **2.**
Paper folders are created in `E:\MATHS` if it exists, otherwise in `Documents\Sumit Papers`.

## Buttons

The interface is in Hinglish. Here is what each button does:

| Button | Action |
|---|---|
| **Demo** | Prepares the demo paper folder |
| **Chuno** (Choose) | Selects an existing paper folder |
| **Naya** (New) | Creates a new folder and opens template `paper.txt` / `eq.txt` in Notepad |
| **paper.txt / eq.txt kholo** (Open) | Opens both files in Notepad |
| **1. Equations check** | Builds the equation preview (`eq-check.png`) |
| **2. PageMaker mein type karo** (Type into PageMaker) | Typesets the full paper in PageMaker |
| **Format help** | Opens the input format guide ([FORMAT-HELP.txt](FORMAT-HELP.txt)) |

## Figures

Put figures in the paper's `Diagrams` folder as `fig01.emf`, `fig02.emf` … (CorelDRAW: File → Export → EMF) and reference them with `X|[आकृति 1]`. Keep figures narrower than 110 mm.

---

## Project structure

```
Sumit Paper Tool/
├── Setup.bat / setup.ps1      Desktop shortcut and software check
├── PaperTool.ps1              Main window (buttons and log)
├── FORMAT-HELP.txt            Input format guide for paper.txt / eq.txt
├── PEHLE PADHO.txt            Quick start (Hinglish)
├── Demo Paper/                Demo: 4 questions, 9 equations, 1 figure
│   ├── paper.txt, eq.txt
│   ├── Diagrams/fig01.emf
│   └── Equations/e01..e09.wmf
├── template/                  Templates used by the "Naya" (New) button
└── scripts/
    ├── latex-eq.ps1           LaTeX → MathType equations (.wmf) + eq-check.png
    ├── make-paper-rtf.ps1     paper.txt → Kruti Dev RTF
    ├── insert-eqs.ps1         Replaces [eNN] markers with equations in PageMaker
    ├── pm-dde.ps1             Sends commands to PageMaker over DDE
    ├── fig-template.ps1, pdf-pages.ps1
    └── lib/                   find-apps, make-rtf.js, make-equations, copy-v
```

---

Developed by **Sumit**
