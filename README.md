# forev-r

A soothing, indefinitely running Linux data science terminal screensaver tailored for the R ecosystem.

**[Launch the live screensaver](https://ataustin.github.io/forev-r/)**

## Features

* **Live daily updates (`feeds.json`):** A scheduled GitHub Action runs an R script (`scripts/update_feeds.R`) once a day to pull fresh packages and community highlights—no server or database required.
  * **Posit & tidyverse:** Recently updated GitHub repositories, with exported function names parsed directly from each package's `NAMESPACE` file.
  * **CRAN:** Recent package releases via `crandb`.
  * **R Weekly:** Latest episodes from the R Weekly Highlights podcast RSS feed.
  * **Bluesky `#rstats`:** Package announcements linking to GitHub, `r-universe.dev`, or CRAN.
* **Realistic R workflows:** Weighted rotation mixing live discoveries with core staples (`xgboost`, `arrow`, `duckdb`, `tidymodels`, `dplyr`, `tidyr`, `recipes`, `data.table`, and `targets`), complete with dynamic command durations and `Rscript` batch output.
* **Lightweight & leak-free:** Automatically prunes lines as they scroll past the top of the viewport so it can run indefinitely in a browser tab without memory creep.
* **Safe by design:** All terminal output and fetched `feeds.json` values are rendered strictly via `textContent` / `createTextNode` (never `innerHTML`).
* **Customizable HUD:** Move your mouse or tap the screen to reveal auto-hiding controls:
  * **Themes:** Ubuntu Dark, Phosphor Green, Amber CRT, and Nord.
  * **Speed:** Zen, Normal, and Brisk.
  * **Controls:** Pause/Resume (`Space`), Clear, and Fullscreen, plus a live/fallback feed status badge.
* **Easter eggs:** Occasional classic Linux nods and `#rstats` community jokes tucked into the rotation.

## How It Works

```text
forev-r/
├── index.html                        # Single-file terminal UI & workflow engine
├── feeds.json                        # Auto-updated daily by GitHub Actions
├── scripts/
│   └── update_feeds.R                # Fetches CRAN, GitHub, R Weekly & Bluesky
└── .github/
    └── workflows/
        └── update-feeds.yml          # Daily scheduler that commits feeds.json

```

If `feeds.json` can't be loaded (for example, when opening `index.html` locally offline), the screensaver automatically falls back to a built-in set of R packages.


## Credits

* **Design:** Adam Austin
* **Code:** Gemini Helium
