# How to update the CV

Everything on the CV page (and in the PDF) comes from the four files in this
folder. **You never need to edit `cv.qmd`** to add or change an entry — just
change a spreadsheet and render again:

```bash
quarto render cv.qmd
```

## Before you start: three things that make mistakes hard

**1. Excel is fine.** Open the files in Excel, save, done. It does not matter
whether Excel saves them with `;` or `,` between the columns, or in UTF-8 or
not — the CV reads both. (If Excel asks, *CSV UTF-8* is still the best choice.)

**2. Look at the CV check after every render.** Rendering lists anything that
looks wrong, at the top of the render log (in RStudio: the *Background Jobs*
pane). It tells you the file, the **row number as Excel shows it**, and the
column. It catches the mistakes that are otherwise invisible:

| what you see in the log | what happened |
|---|---|
| `section 'educaton' is not used in cv.qmd, so this row is not shown` | a typo in `section` or `status`: the row silently disappears from the CV |
| `'4,7E+149' looks like Excel turned it into a number` | Excel "helpfully" converted text like `47, e148` — retype it |
| `url: '/https://...' does not start with http` | a broken link, usually a stray character |

If the log shows nothing, the data is clean.

**3. Don't type anything that changes with time.** The CV works these out for
you:

| instead of… | write… | and the CV will… |
|---|---|---|
| remembering to delete `[planned]` after a course | `Jul. 2027 [planned]` | drop `[planned]` by itself once July 2027 is over |
| changing `accepted at` to `presented at` | `accepted at the` in `verb`, and the `date` | show *presented at* once the conference month is over |
| counting reviewed papers | `Ad hoc reviewer ({total} reviewed papers) for:` | add up the `(1)`, `(2)`… at the end of the bullets below |
| copying a paper into another section | `{pub: Tails or Types}` | insert the entry from `publications.csv` (see below) |

Dates are recognised when written like `Jul. 2026`, `Sept. 2026` or `May 2026`
(the last one in the cell counts).

## Rules that apply everywhere

* Inside any cell you can use markdown: `**bold**`, `*italic*`,
  `[text](https://link)`. A plain `https://...` address is turned into a short
  link automatically (`https://doi.org/10.1037/xxx` shows as `doi:10.1037/xxx`).
* In the **details** column, separate several bullet points with a vertical
  bar `|`.
* **The order of the rows is the order on the page.** To put a new publication
  at the top of its list, insert its row at the top of its group.

## Write each paper or talk once

A paper belongs in `publications.csv` and a talk or poster in
`conferences.csv` — **only there**. To mention one again elsewhere (for
example under *Involvement in Research Groups*), put a reference in the `text`
cell of `bullets.csv`:

```
{pub: Tails or Types}             -> the publication whose title starts with these words
{conf: Super Learning Bros}       -> the conference entry whose title starts with these words
{pub: Tails or Types} Code: https://github.com/...   -> you can add text after it
```

When the paper moves from *Under Review* to *Published*, you change it in
`publications.csv` and every mention follows. If a reference matches no title,
or more than one, the render stops and tells you which — add more words of
the title.

---

## events.csv — entries with a date on the right

Used for the current position, education, previous positions, institutional
activities and teaching.

| column | what it is |
|---|---|
| `section` | which part of the CV the row belongs to (see the list below) |
| `what` | the bold first line (job title, degree, tool name…) |
| `where` | the italic second line (institution…) |
| `when` | the date, shown on the right |
| `details` | bullet points under the entry, separated by `|` |
| `icon` | optional emoji shown before `what` on the web page (the language flags); left out of the PDF |

If `when` is empty (languages, software), `where` is shown on the right
instead — that is how *R / RStudio … Proficient* ends up on one line.

`section` must be one of:
`current-position`, `education`, `previous-positions`, `institutional`,
`teaching`.

**Changing jobs:** move the row from `current-position` to `previous-positions` and
replace `Present` in `when` with the end date.

---

## publications.csv — papers, preprints, preregistrations, abstracts

One row per publication, printed as:

> **authors** (year). title. *journal*, volume. **label:** link. note

| column | what it is |
|---|---|
| `status` | `Published`, `Under Review`, `Preregistration`, `In Preparation` or `Published Abstract` |
| `authors` | the author list — write your own name as `**Perugini, A.**` so it comes out in bold |
| `year` | leave empty for work that is not published yet |
| `title` | the title, without the final full stop |
| `journal` | the journal name (printed in italics); leave empty if there is none |
| `volume` | volume / issue / pages, e.g. `47, e148` — **watch this one in Excel** (see the check above) |
| `url` | the DOI or link |
| `url_label` | optional word before the link, e.g. `Preprint` |
| `note` | optional: anything extra at the end (the column can be left out) |

**To add a publication:** add one row and choose the `status`; the numbered
list renumbers itself. **When a paper is accepted:** change its `status`, fill
`year`, `journal` and `url` — and remove `url_label` if it said `Preprint`.

---

## conferences.csv — talks and posters

Printed as:

> **authors** title. **type** verb event, location, date.

| column | what it is |
|---|---|
| `authors` | the author list (`**Perugini, A.**` for your name) |
| `title` | the title of the talk or poster |
| `type` | `Poster`, `Talk`, `Mini-Talk`, `Video-Poster`, `Symposium`… (printed in bold) |
| `verb` | `accepted at the` for a future conference (it turns into *presented at the* by itself), otherwise `presented at the`, `at the`, `at`… |
| `event` | the name of the conference |
| `location` | e.g. `Brixen (Italy)` |
| `date` | e.g. `Feb. 2025` — needed for *accepted → presented* to work |
| `url` | optional link |

---

## bullets.csv — plain lists

Used for awards, research groups, peer review, organization of scientific
meetings, public outreach and skills.

| column | what it is |
|---|---|
| `section` | which part of the CV (see below) |
| `subsection` | optional sub-heading; a new sub-heading starts wherever this text changes |
| `kind` | leave empty for a bullet point, or write `text` for a normal paragraph |
| `text` | the content; may contain `{pub: …}`, `{conf: …}`, `{total}`, `[planned]` |
| `details` | sub-bullets, separated by `|` |

`section` must be one of:
`awards`, `research-groups`, `peer-reviews`, `organizational`, `outreach`,
`skills`.

---

## Adding a whole new section

1. Add the rows to the right file, with a new `section` name.
2. Open `cv.qmd` and add, where you want it to appear:

````markdown
## Title of the new section

```{r}
cv_events("my-new-section")     # or cv_bullets("my-new-section")
```
````

Until you do step 2, the CV check will remind you that those rows are not
shown.
