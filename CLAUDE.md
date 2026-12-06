# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Static marketing/portfolio site for BenByteCode (benbytecode.com), built with Astro 5 and Tailwind CSS v4. There is no backend, no test suite, and no linter configured.

## Commands

- `npm run dev` — dev server at http://localhost:4321
- `npm run build` — static build to `./dist/` (this is the only correctness check available; run it after changes)
- `npm run preview` — serve the built `dist/` locally

## Architecture

- **Pages** (`src/pages/*.astro`) are file-based routes: `/`, `/projects`, `/about`. Each page wraps its content in `Layout.astro` and must supply its own `<main class="flex-grow">` — the layout renders `Header`, the slot, then `Footer` inside a `min-h-screen flex flex-col` wrapper, so `flex-grow` on `<main>` is what keeps the footer pinned to the bottom.
- **Content is data-driven from JSON** in `src/data/`:
  - `projects.json` → rendered by `projects.astro` via `ProjectCard.astro`. A `liveUrl` of `"#"` renders the button as "In Development" instead of "View Live".
  - `team.json` → rendered by `about.astro`. Each page declares a local TypeScript interface for its JSON shape; keep these in sync when adding fields.
- **Nav links** are defined in the `links` array in `Header.astro` (used for both desktop and mobile menus; mobile toggle is a small inline `<script>`).

## Styling (Tailwind v4 — important)

- Tailwind is wired in through `@tailwindcss/vite` in `astro.config.mjs` and `@import "tailwindcss"` in `src/styles/global.css`.
- **Custom theme colors live in the `@theme` block of `src/styles/global.css`** (`code-blue`, `code-green`, `code-purple`). `tailwind.config.js` is a leftover v3-style config and is **not loaded** (there is no `@config` directive), so edits there have no effect — e.g. `ben-purple` and the `mono` font family defined there are not actually available. Note `code-purple` is actually an orange (`#FC9867`).
- `about.astro` builds class names dynamically from `team.json`'s `color` field (e.g. `` `border-${member.color}/50` ``). Tailwind generates classes by scanning source text, so interpolated class names are fragile: the current values (`code-blue`, `code-green`) do produce CSS, but after adding a new color value, run `npm run build` and grep `dist/_astro/*.css` to confirm the classes were emitted.
- Site is dark-only (`class="dark"` on `<html>`, `bg-gray-900` body). Section headings use the `<Name />` JSX-tag motif (`&lt;` … `/&gt;` in `text-code-blue`).

## Deployment

Pushing to `main` deploys to production automatically. Treat every push to `main` as a production deploy. The `dev` and `test` branches also auto-deploy, to public preview URLs (`https://<branch>.d3398yk51xv8lb.amplifyapp.com`). Full write-up (in Korean): `docs/deployment.md`.

- **Build:** AWS Amplify Hosting (app `d3398yk51xv8lb`, region `us-east-2`) builds `main` using `amplify.yml`: `npm ci` → `npm run build` → serves `dist/`. The repo's `amplify.yml` overrides the build spec stored in the Amplify console.
- **Redirects/rewrites are not configured in `amplify.yml`** — the build spec has no such key, and anything added there is silently ignored. Amplify-level rules live in the console (Hosting → Rewrites and redirects; currently none). Don't add an SPA-style `/<*>` → `/index.html` rewrite: this is a multi-page static site and it would break `/projects` and `/about`.
- **DNS and edge:** Cloudflare sits in front of Amplify (proxied DNS for `benbytecode.com` and `www`). The apex → `www` 301 is handled by a Cloudflare Redirect Rule, not by Amplify.
- Inspect state read-only with the AWS CLI, e.g. `aws amplify list-jobs --region us-east-2 --app-id d3398yk51xv8lb --branch-name main`.

## Notes

- `README.md` is the unmodified Astro starter template and its file tree is out of date (references `Navbar.astro`, `vite.config.js`, which don't exist).
- Static assets are served from `public/` (logo and favicon under `public/images/`).
