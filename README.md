# Sumit Paper Tool

**Hindi Maths MCQ → PageMaker, ek click mein.**
Sawal, options, uttar aur vyakhya ko ek simple text file mein likhiye. Tool unhe **Kruti Dev 010** font mein badal kar, **MathType** equations aur figures ke saath, seedha **Adobe PageMaker 7.0** mein type kar deta hai (A4, 2 column).

> Windows tool for typesetting Hindi maths MCQ papers: write questions in plain Unicode text + LaTeX equations, and it builds the PageMaker 7.0 file with Kruti Dev text, MathType equations and figures.

![Sumit Paper Tool ki main window](docs/screenshots/1-tool-window.png)

---

## Ye kya karta hai?

Hindi maths paper PageMaker mein banane mein sabse zyada samay teen kaam lete hain: Kruti Dev mein typing, har equation MathType mein alag banana, aur use sahi jagah lagana. Ye tool teeno kaam khud karta hai:

| Aap likhte hain | Tool banata hai |
|---|---|
| Hindi **Unicode** mein sawal (Google Input Tools / Windows Hindi keyboard) | **Kruti Dev 010** text |
| Equation **LaTeX** mein, jaise `\frac{1}{2}` | **MathType** equation, text mein sahi jagah |
| `[आकृति 1]` likh kar | `Diagrams\fig01.emf` figure |
| `(C)` aakhri option ke baad | Sahi uttar **bold** mein |

---

## Kaise kaam karta hai (4 step)

```
 paper.txt + eq.txt  ──►  1. Equations check  ──►  2. PageMaker mein type karo  ──►  .pmd file taiyar
 (Notepad mein likho)     (galti yahin pakdo)       (1-2 minute, apne aap)
```

### 1. `paper.txt` mein sawal likhiye

Har line ek cheez hai. Line ki shuruaat ka akshar batata hai ki wo kya hai, aur hisse `|` se alag hote hain.

![paper.txt ka namoona](docs/screenshots/2-paper-txt.png)

| Shuruaat | Matlab | Namoona |
|---|---|---|
| `H\|` | Heading (bold) | `H\|डेमो पेपर - गणित` |
| `Q\|` | Sawal: number aur text | `Q\|1.\|भिन्नों [e01] और [e02] का योग है :` |
| `O\|` | Do options; aakhri hissa = sahi uttar | `O\|(C) 1\|(D) [e05]\|(A)` |
| `V\|` | Vyakhya (pehli line par "व्याख्या :" apne aap) | `V\|[e06]` |
| `X\|` | Option jitni jagah chhod kar line (figure, sawal ka baaki hissa) | `X\|[आकृति 1]` |
| `B\|` | Khaali line (har sawal ke baad) | `B\|` |

Text ke andar: `x^{2}` = power, `f_{i}` = neeche chhota, `[e07]` = equation number 7, `[आकृति 3]` = figure 3.

### 2. `eq.txt` mein equations likhiye (LaTeX)

![eq.txt ka namoona](docs/screenshots/3-eq-txt.png)

`\frac{}{}` bhinn, `\sqrt{}` root, `x^{2}` power, `\times` ×, `\div` ÷, `\Rightarrow` ⇒, `\pi` π, `\theta` θ … Poori list [FORMAT-HELP.txt](FORMAT-HELP.txt) mein hai.

### 3. "1. Equations check" dabaiye

Saari equations ki ek photo banti hai (`eq-check.png`). PageMaker mein jaane se pehle har equation yahin dekh lijiye, kyunki galti pakadne ki sabse aasaan jagah yahi hai.

<img src="docs/screenshots/4-eq-check.png" alt="Equations check ki photo" width="260">

### 4. "2. PageMaker mein type karo" dabaiye

Tool ye kaam apne aap karta hai:

1. `paper.txt` check karta hai. Galti ho to line number ke saath batata hai.
2. Saari equations MathType files (`Equations\e01.wmf` …) mein banata hai.
3. Kruti Dev text ki RTF file banata hai.
4. PageMaker mein naya A4, 2-column file banata hai, ya jo file khuli hai uske end mein naya page jodta hai (pehle backup banta hai), aur text place karta hai.
5. Har `[eNN]` ki jagah MathType equation lagata hai aur file save kar deta hai.

> Equations lagte waqt mouse/keyboard mat chhuiye (har equation lagbhag 1 second leti hai). Is dauraan PageMaker mein koi dusri file bhi mat kholiye.

---

## Zaroori software

- Windows (PowerShell 5.1, Windows ke saath aata hai)
- Adobe PageMaker 7.0
- MathType 5.x
- Kruti Dev 010 font

## Install

1. Ye repo download kijiye (**Code → Download ZIP**) aur **Extract All** kijiye. Zip ke andar se mat chalaiye.
2. `Setup.bat` par double-click kijiye.
   - Desktop par **Sumit Paper Tool** shortcut ban jayega.
   - Ye bata dega ki PageMaker, MathType aur Kruti Dev mile ya nahi.
3. Pehli baar: shortcut kholiye → **Demo** → **2. PageMaker mein type karo**. Demo mein 4 sawal, 9 equations aur 1 figure hain.

Apna paper: **Naya** → `paper.txt` aur `eq.txt` bhariye → **1.** → **2.**
Paper folder `E:\MATHS` mein bante hain (agar hai), warna `Documents\Sumit Papers` mein.

## Buttons

| Button | Kaam |
|---|---|
| **Demo** | Demo paper folder taiyar karta hai |
| **Chuno** | Pehle se bana paper folder chuniye |
| **Naya** | Naya folder + namoone wali `paper.txt` / `eq.txt` Notepad mein kholta hai |
| **paper.txt / eq.txt kholo** | Dono files Notepad mein |
| **1. Equations check** | Equations ki photo (`eq-check.png`) |
| **2. PageMaker mein type karo** | Poora paper PageMaker mein |
| **Format help** | Likhne ka poora tareeka ([FORMAT-HELP.txt](FORMAT-HELP.txt)) |

---

## Folder structure

```
Sumit Paper Tool/
├── Setup.bat / setup.ps1      Desktop shortcut + software check
├── PaperTool.ps1              Main window (buttons, log)
├── FORMAT-HELP.txt            paper.txt / eq.txt likhne ka tareeka
├── PEHLE PADHO.txt            Install aur pehli baar chalane ke steps
├── Demo Paper/                4 sawal, 9 equations, 1 figure ka demo
│   ├── paper.txt, eq.txt
│   ├── Diagrams/fig01.emf
│   └── Equations/e01..e09.wmf
├── template/                  "Naya" button ki namoona files
└── scripts/
    ├── latex-eq.ps1           LaTeX → MathType equation (.wmf) + eq-check.png
    ├── make-paper-rtf.ps1     paper.txt → Kruti Dev RTF
    ├── insert-eqs.ps1         PageMaker mein [eNN] ki jagah equations lagana
    ├── pm-dde.ps1             PageMaker ko DDE se commands bhejna
    ├── fig-template.ps1, pdf-pages.ps1
    └── lib/                   find-apps, make-rtf.js, make-equations, copy-v
```

## Figures

`Diagrams` folder mein `fig01.emf`, `fig02.emf` … rakhiye (CorelDRAW: File → Export → EMF) aur `paper.txt` mein `X|[आकृति 1]` likhiye. Chaudai 110 mm se kam rakhiye.

---

Developed by **Sumit**
