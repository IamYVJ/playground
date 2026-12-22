# Playground

A showcase landing page for the small web apps and games I build and host on GitHub Pages.

**Live:** https://iamyvj.github.io/playground/

## About

This is the index for my "playground" — a single, self-contained `index.html` (inline CSS and
JavaScript, no build step) that links out to each project's live demo and source code. Every
project listed here is its own repository, served via GitHub Pages.

Features:

- Light / dark theme toggle (remembers your choice, defaults to your system preference)
- Live search and tag filtering across all projects
- Favourites: star any card to find it again under the Favourites tab
- Recently played row, and a button that opens a random game
- Responsive card grid that collapses to a single column on phones
- Sort by most popular (default) or newest, using per-project visitor counts
- An idea form in a popup, for people to suggest a game or tool
- Installable as an app on phones and desktops (PWA), with an offline launcher
- Fully static and client-side — no backend of its own

## Third-party services

The page makes these outside requests, and nothing else:

- **[GoatCounter](https://www.goatcounter.com/)** (`yvj.goatcounter.com`) — a cookie-free pageview
  count. The page also reads back per-project visitor totals for the footer count and the popularity
  sort. If it is blocked, the counts are hidden and cards stay in newest-first order.
- **[Web3Forms](https://web3forms.com/)** — receives the idea form and emails it to the owner. The
  access key in `index.html` is public by design; it only routes mail. It is only contacted when
  someone sends the form.
- **[hCaptcha](https://www.hcaptcha.com/)** — the spam check on that form, loaded only when the popup
  is opened. It must also be switched on for the key in the Web3Forms dashboard.

[`privacy.html`](privacy.html) is the public privacy page (linked from the footer). It covers these
services plus the ones individual projects use (PeerJS multiplayer, the self-hosted game server,
Snapwall's Google Drive back end and a few others),
and it is the policy URL the Android and iOS store listings point to. Update it when a project adds an
outside service.

## Adding a project

Project links are generated from a single data array near the top of the `<script>` in
`index.html`. Each entry looks like:

```js
{ name: 'Display Name', repo: 'repo-slug', description: 'One-line description.', tags: ['JS', 'data'] }
```

Both links are derived from `repo`:

- **Code:** `https://github.com/IamYVJ/{repo}`
- **Live:** `https://iamyvj.github.io/{repo}/`

The `{repo}` slug is case-sensitive in both URLs, so use the repository's exact casing. An optional
`status` field (`"New"`, `"WIP"`, or `"Beta"`) renders a small badge on the card.

Optional flags:

- `noLive: true` — hides the Live button, for a repo with no Pages site (e.g. a CLI script).
- `pendingLive: true` — keeps the Live button but tells the link checker the Pages site is still
  deploying, so a 404 is a warning instead of a build failure. Remove it once the site is up; the
  checker reports when a flagged link starts resolving.
- `minAge: 18` — an optional age rating (a whole number) for a project with mature themes. The
  website lists the project as usual; the Android and iOS apps hide it. See
  [Mature games in the apps](#mature-games-in-the-apps).

## Favourites and recently played

Both lists are kept in the visitor's own browser (`localStorage` keys `yvj-favourites` and
`yvj-recents`, each a JSON array of repo slugs) and are never sent anywhere. Recently played holds
the last 12 projects opened from this page. If the browser blocks storage, both work until the page
is closed. The iOS app keeps its own separate lists.

## projects.json

`projects.json` is the `PROJECTS` table as JSON, served at
https://iamyvj.github.io/playground/projects.json for the Android and iOS apps. It is generated, so
edit `index.html`, not the JSON. `node scripts/refresh-dates.mjs` rebuilds it on every run (the
weekly *Refresh project dates* workflow commits it), and `--check` fails if it is out of date. Each
project carries `name`, `repo`, `bucket` (`tools`, `games` or `both`), `description`, `tags`,
`status`, `date`, `live` (null when `noLive`), `code`, `noLive`, `pendingLive` and `minAge`, with
unset fields as `null` or `false`.

## Mobile apps

`mobile/android` is the Android app, a Trusted Web Activity made with Bubblewrap that opens this
site full screen. `mobile/ios` is a native SwiftUI catalogue that reads `projects.json` and opens
each project in a WebKit view. Each has its own README and its own workflow
(`.github/workflows/android.yml`, `.github/workflows/ios.yml`), which run only when that folder
changes, so site edits and the weekly date refresh never start an app build. The link checker,
the date refresh and the service worker only look at `index.html` and the files it names, so the
`mobile/` folder doesn't affect them.

### Mature games in the apps

Both apps are meant to be rated 13+, so they leave out projects whose `minAge` is above 13. The ages
follow the stricter of the two stores: 18 for frequent simulated gambling (Count 21, Roulette Odds)
and 16 for frequent mature themes (Local Secret Hitler). To show a project in both apps again,
delete its `minAge` and rebuild `projects.json`; neither app needs an update.

- **Android** shows this website, so the page has to know it is inside the app. The app starts at
  `/playground/?app=android`; the page notes that in `sessionStorage`, which lasts while the app
  moves between games and back, and takes it off the address. Ordinary Chrome tabs, even on the same
  phone, still list everything. The limit is `ANDROID_APP_AGE` in `index.html`.
- **iOS** filters `projects.json` itself (`appAgeRating` in `ProjectStore.swift`), with a setting to
  show the hidden games.

This hides the cards. It does not lock the pages: a link straight to a hidden game's own address
still opens it, in a browser or in the Android app.

## Installable app (PWA)

The page installs as an app: an **Install** button appears where the browser supports it (Chrome
and Edge on Android and desktop), and on iPhone and iPad it shows how to use **Share → Add to Home
Screen** instead.

- [`manifest.webmanifest`](manifest.webmanifest) sets `scope` to `/`, so every project on
  `iamyvj.github.io` opens inside the app window rather than the browser. When running installed,
  the cards' Live links open in place instead of in a new tab.
- [`sw.js`](sw.js) caches the launcher so it opens offline. It is network-first, so online the app
  always shows the live page (allowing for GitHub Pages' own 10-minute cache); on a connection
  slower than 3 seconds it shows the saved copy and stores the fresh one for next time. It can only cover
  `/playground/`: the games and tools themselves work offline only if their own repo ships a service
  worker. Bump its `VERSION` only when the list of cached shell files changes.
- The icons in [`icons/`](icons) are generated; rebuild them after changing the brand colours:

```bash
powershell -ExecutionPolicy Bypass -File scripts/app-icons.ps1
```

## Social preview

`og.png` (1200×630) is the image shown when the link is shared. It is generated, not
hand-drawn — rebuild it after changing the wording or brand colours:

```bash
powershell -ExecutionPolicy Bypass -File scripts/og-image.ps1
```

The `og:image` and `twitter:image` tags point at the absolute URL, because crawlers fetch
the image without a page context and a relative path silently yields no preview.

## Maintenance

Two scripts keep the list honest. Both are dependency-free and need Node 20+.

```bash
node scripts/refresh-dates.mjs          # rewrite every date: from the repo's real last push
node scripts/refresh-dates.mjs --check  # report drift without writing; exits 1 if any
node scripts/check-links.mjs            # verify every Code and Live URL resolves
```

`check-links` verifies Code links against the GitHub API repo list rather than fetching each
`github.com` page — dozens of rapid unauthenticated requests from one IP trip GitHub's secondary
rate limit, which is strict on CI runners. Live links are probed over HTTP (only the Pages host
can confirm a site is served) with retries on 429 and 5xx.

In CI the workflow runs `refresh-dates --add`, which also adds a bare card (name, GitHub link, a Live
link when Pages is enabled, and the GitHub description) for every repository that exists on GitHub
but is missing from `PROJECTS`. Write the real description afterwards. Repos that should never be
listed live in [`scripts/ignored-repos.json`](scripts/ignored-repos.json); forks and archived repos
are skipped automatically. Without `--add` the script only reports them.

Both run in CI ([`.github/workflows`](.github/workflows)):

- **Refresh project dates** — Mondays 06:00 UTC, Fridays 22:00 IST, and on demand. Commits any date
  changes and new cards, and closes the "Unlisted repos found" issue once nothing is unlisted.
- **Check links** — on every push and PR touching `index.html` or `scripts/`, plus Mondays.
  Fails the build on a broken Code or Live URL.

Card order is derived from the hard-coded `date` values at parse time, so the page still makes
no network call to render — the automation just keeps those values accurate.

## License

[MIT](LICENSE) © Yashvardhan Jain
