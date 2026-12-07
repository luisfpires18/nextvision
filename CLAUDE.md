# Next Vision Films

Rebuild of https://www.nextvisionfilms.com (Portuguese film production company, "NVF") as a
cinematic, bilingual (PT/EN) static site. The owners edit content themselves through an admin
at `nextvisionfilms.com/admin`, which commits to this repository. No CMS, no database.

## Stack

Astro 7.2.10 · `@astrojs/cloudflare` 14.2.6 · `@astrojs/mdx` 8 · wrangler 4.128.0 ·
TypeScript 5.9.3 strict · plain CSS custom properties · npm, one lockfile · Node >= 22.12.0.
No UI framework, no CSS framework, no animation library, no GSAP, no WebGL.

## Commands

```bash
git config core.hooksPath scripts/hooks   # once: refuses force-push/deletion of dev and master
npm install
npm run fonts:build      # once per clone; needs Python + fontTools
npm run media:pull       # once per clone; restores media/dist/ from R2 (read-only keys); verify fails without it
npm run dev              # http://localhost:4321
npm run check            # astro check
npm run verify           # every validator and test + build; run before committing
npm run test:forms       # contact endpoint; needs `npm run dev` running; not part of verify
npm run preview:cloudflare  # the BUILT Worker under workerd
```

- `.ai/checks.sh` is the fast pre-merge gate: a subset of `verify` with no build.
- On Windows with `core.autocrlf=true`, `test:admin` and `validate:legal` fail because they
  expect LF. CI runs on Linux. Windows setup: `docs/HANDOVER.md` §4.
- If build output looks stale, stop the dev server and `rm -rf dist .astro`.

## Branches, deploy, release

| Branch | Workflow | Worker | URL |
|---|---|---|---|
| `dev` (default, integration) | `dev.yml` | `dev` | https://dev.nextvisionfilms.com |
| `master` (release) | `prod.yml` | `next-vision-films-production` | https://www.nextvisionfilms.com (live) |

Every push to `dev` deploys the dev site. Every push to `master` deploys production. `master`
also receives the owners' admin commits (Publicar) and `media-ingest.yml` commits. Never develop on it.

Release to production (commands: `docs/HANDOVER.md` §1). The owner allows production releases
here without asking:

1. Merge `master` into `dev` first, so the owners' admin edits are kept.
2. Let the `dev` deploy finish and confirm https://dev.nextvisionfilms.com.
3. Merge `dev` into `master` with a merge commit (`git merge --no-ff dev`). Never squash or rebase.
4. Confirm the live result on https://www.nextvisionfilms.com.

## Production safety

- Production changes only through a `dev -> master` merge or an owner's Publicar. Nothing else.
- Never call `wrangler deploy` directly. Deploys go through CI or `scripts/deploy.mjs`
  (`npm run deploy:dev` / `deploy:prod`, emergency only, both run `verify`). The target Worker
  is chosen at build time by `CLOUDFLARE_ENV`; `wrangler deploy --env prod` on a build made
  without it exits 0 and deploys to `dev`.
- Never rename the prod Worker. The live domains are bound to it.
- Never force-push or delete `dev` or `master`. Branch protection is not configured on GitHub;
  only `scripts/hooks/pre-push` enforces this, and only where it is installed.
- Never commit secrets: no `.env` files, R2 keys, API tokens, or account ID paired with a token.
- Never commit media binaries. They belong in R2: `nvf-media` (delivery) and
  `nvf-source-archive` (private sources).
- Do not touch DNS, attach a domain, make a bucket public, or create infrastructure, a database
  or a CMS without an explicit request.
- Do not run `npm run archive:source`. Its origin now serves this rebuild and would overwrite
  the WordPress archive.
- `media:sync` and `media:backup` are dry runs without `--execute`; deletion also needs `--delete`.
- `docs/Smash/` (owner source media, gitignored) and `source-archive/` are read-only. Never
  commit, rename or transcode them. Run `npm run media:backup` after adding source media.
- The `dev` Worker gets no production Turnstile widget and no analytics token, and
  `PUBLIC_MEDIA_BASE_URL` stays unset. Its contact form answers `503 not-configured` by design.

## Content rules

- The archived original site is the source of truth for content. Do not invent, rewrite,
  shorten, translate or correct existing copy, including typos. Unknown values are written
  `UNKNOWN` and raised as a question. `docs/content/` and the source archive are never edited.
- Copy or SEO changes are proposals: a diff against the archived original, approved by the
  owner before it is applied. Fixes that change no words (a heading level) are not copy changes.
- Published copy declares its source page with `v('...', '/sobre/')`; `validate:data` checks it
  word for word. Copy may be selected for a shorter context, never rewritten.
- Legal text is never edited or retyped; regenerate with `npm run legal:build`. Portuguese only.
- Nothing exists in English unless it was authored in English. Proper nouns are not translated.
  `PAGE_LOCALES` in `src/i18n/routes.ts` is the one declaration of which page exists in which locale.
- Never run Humanizer or any rewriting pass over copy taken from the site. New copy only.
- The contact form sends to `geral@nextvisionfilms.com`. No page publishes an email address
  until the owners choose one (`emailStatus` in `src/content/settings/site.yml`).

## Design and code rules

- Colour, type, spacing and motion are CSS custom properties in `src/styles/tokens.*.css`.
  No component contains a raw hex, px size, font family, duration or easing.
- Fonts: Barlow, Barlow Condensed, Space Mono. Self-hosted static TTF sources, built by
  `scripts/build-fonts.mjs`. No font CDN, no substitute faces. Barlow Thin is weight 250 and
  ExtraLight 275.
- Motion: three tiers (`full`, `reduced`, `minimal`) decided once in `src/lib/motion/tier.ts`
  and published on `<html data-motion>`. Read it; never add a `prefers-reduced-motion` block.
  Animate only `transform` and `opacity`. No scroll-jacking, no script-driven cursor.
  Design v2 durations (such as the 900 ms slide) stand. No new motion library without approval.
- Header scroll offset: `scroll-padding-block-start` on `<html>` only; a `scroll-margin` adds to it.
- Accessibility: one `<h1>` per page, accessible names on every control, visible focus, a touch
  and keyboard equivalent for every hover behaviour, no text pair below 4.5:1.
- Media: components ask for a key. `src/lib/media.ts` is the one place a delivery origin is
  joined. `src/data/media-manifest.json` is the only media authority and holds no host. Add
  media with a recipe entry plus `media:build`, never a hand-edited path (`docs/MEDIA_PIPELINE.md` §5).
- Aspect ratios are read from the footage (`src/lib/project-page.ts`), never typed.
- One project template, `src/pages/portfolio/[slug].astro`. No per-project branches or tier flags.
- Contact form: `/obrigado/` is only the endpoint's answer to a POST, never a link. Turnstile is
  verified server-side and fails closed. The contract lives in `src/config/forms.ts`. Never log
  message content. Never read a secret from `import.meta.env`.
- Analytics: Cloudflare Web Analytics only, declared in `src/config/analytics.ts`. No GA4, ads,
  cookies or pixels. `ANALYTICS_SPA` stays `false`: `true` triples page views with ClientRouter.
- PWA: never cache video, never precache `public/__generated/`, stay under 20 MB, never
  auto-reload on update. `skipWaiting()` has one call site, behind a reader message.
- Icons are downscales of `source-assets/brand/NVF.png` (`npm run icons:build`). Originals in
  `source-assets/brand/` and `public/brand/` are never edited.

## Gotchas

- Import `z` from `astro/zod`, not `astro:content`. It is zod v4: `z.email()`, `z.url()`.
- `output: 'hybrid'` is gone. Use `output: 'static'` plus `export const prerender = false`.
  `src/pages/api/contact.ts` is the one such route.
- `session: false` is required in `astro.config.mjs`, or deploy fails on a missing `SESSION`
  KV binding. Never hand-set `main` or the assets binding in `wrangler.jsonc`.
- `Astro.locals.runtime.env` and `Astro.clientAddress` throw. Use
  `import { env } from 'cloudflare:workers'` (`src/lib/forms/env.ts`) and the `CF-Connecting-IP` header.
- `trailingSlash: 'always'` applies to endpoints: the form posts to `/api/contact/`.
- `_redirects` and `_headers` are validated server-side at deploy; `wrangler dev` is more
  permissive. A `_redirects` rule line carries no trailing comment.
- `compatibility_date` is pinned to the workerd that wrangler bundles. Raise it only with wrangler.
- `[hidden]` loses to any author `display`. An element toggled with `el.hidden` needs its own
  `[hidden] { display: none }` rule.
- `<html data-loader>` is a state flag; the overlay is `data-loader-overlay`. Never query `[data-loader]`.
- A `<video>` over a `<picture>` carries no `poster`. A font `preload` names the face the page renders.
- In `public/_headers`, only content-addressed `/__media/*` is `immutable`. Fonts and brand PNGs are not.
- Code comments citing `CLAUDE.md §N` mean the old numbered version (`git log -- CLAUDE.md`).

## Docs

- `docs/HANDOVER.md`: run, edit, deploy, CI secrets, fresh clone, content, media, R2.
- `docs/ARCHITECTURE.md`: technical decisions and rejected alternatives.
- `docs/PROJECT_CONTEXT.md`: decision log. `docs/BLOCKED_TODOS.md`: items waiting on the owners.
- `docs/DESIGN_V2_ROLLOUT.md`, `docs/DESIGN_REFERENCES.md`, `docs/MOTION_REVIEW.md`: read before visual work.
- `docs/MEDIA_PIPELINE.md`, `docs/MEDIA_SOURCE_MAP.md`, `docs/SOURCE_ARCHIVE.md`: R2, derivatives, sources.
- `docs/ADMIN_DASHBOARD_PLAN.md`, `docs/ADMIN_COVERAGE.md`: the owners' admin.
- `docs/SEO_I18N_ROLLOUT.md`, `docs/ROUTE_MIGRATION.md`: PT/EN, SEO, old URLs.
- `docs/WEBSITE_AUDIT.md`, `docs/content/`: the original site and its verbatim content (read-only).
- Other `docs/*.md` files are per-phase review records.
