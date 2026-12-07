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
- `about.astro` maps `team.json`'s `color` field to full class strings through a `colorClasses` object (`border-<c>/50`, `text-<c>`, `hover:text-<c>`); unknown values silently fall back to `code-blue`. Tailwind only emits classes whose full names appear literally in source, so never build class names by interpolation (e.g. `` `border-${color}/50` `` — this previously left `border-code-green/50` out of the CSS). When adding a new `color` value to `team.json`, add its entry to `colorClasses` too, then run `npm run build` and grep `dist/_astro/*.css` to confirm the classes were emitted.
- Site is dark-only (`class="dark"` on `<html>`, `bg-gray-900` body). Section headings use the `<Name />` JSX-tag motif (`&lt;` … `/&gt;` in `text-code-blue`).

## Deployment

Pushing to `main` deploys to production automatically. Treat every push to `main` as a production deploy. **Never commit to or push `main` unless the user explicitly asks for it in that request**: always work on a feature branch (`feature/<name>`) and open a PR (the global `pr` skill); merging is the user's call. Each PR into `main` gets an Amplify preview build at `https://pr-<number>.d3398yk51xv8lb.amplifyapp.com` (deleted when the PR closes); feature-branch pushes alone don't build. The `dev` and `test` branches also auto-deploy, to public preview URLs (`https://<branch>.d3398yk51xv8lb.amplifyapp.com`). Full write-up (in Korean): `docs/deployment.md`.

- **Build:** AWS Amplify Hosting (app `d3398yk51xv8lb`, region `us-east-2`) builds `main` using `amplify.yml`: `npm ci` → `npm run build` → serves `dist/`. The repo's `amplify.yml` overrides the build spec stored in the Amplify console.
- **Redirects/rewrites are not configured in `amplify.yml`** — the build spec has no such key, and anything added there is silently ignored. Amplify-level rules live in the console (Hosting → Rewrites and redirects; currently none). Don't add an SPA-style `/<*>` → `/index.html` rewrite: this is a multi-page static site and it would break `/projects` and `/about`.
- **DNS and edge:** Cloudflare sits in front of Amplify (proxied DNS for `benbytecode.com` and `www`). The apex → `www` 301 is handled by a Cloudflare Redirect Rule, not by Amplify.
- Inspect state read-only with the AWS CLI, e.g. `aws amplify list-jobs --region us-east-2 --app-id d3398yk51xv8lb --branch-name main`.

## Notes

- `README.md` is the unmodified Astro starter template and its file tree is out of date (references `Navbar.astro`, `vite.config.js`, which don't exist).
- Static assets are served from `public/` (logo and favicon under `public/images/`).

## 하네스: 사이트 운영 (변경·검증·배포)

**목표:** 사이트 변경을 편집자/검증자 분리와 사용자 승인 게이트를 거쳐 기능 브랜치 PR로 올리고, PR 미리보기와 머지 후 프로덕션 배포를 확인한다.

**트리거:** 사이트 콘텐츠·페이지·스타일 변경, 빌드 확인, 배포·배포 확인, 배포 장애 진단 요청 시 `site-orchestrator` 스킬을 사용하라. 단순 질문은 직접 응답 가능.

**변경 이력:**
| 날짜 | 변경 내용 | 대상 | 사유 |
| --- | --- | --- | --- |
| 2026-12-06 | 초기 구성 | 전체 | - |
| 2026-12-06 | 동적 클래스 절을 colorClasses 매핑 기준으로 갱신, verifier에 grep 허용 | site-content-update, site-build-check, verifier hook | about.astro 테두리 버그 수정 반영, Grep 도구 없는 런타임 대응 |
| 2026-12-06 | 게이트 기본 경로를 기능 브랜치 → PR로 변경, main 직접 푸시는 명시 요청 시에만. 배포 보고서를 브랜치별 파일로 | site-orchestrator, CLAUDE.md Deployment | 사용자 지시 "직접 말하지 않으면 main 커밋 금지, 항상 feature 브랜치 + PR" |
| 2026-12-06 | "명령은 리포 루트에서 실행" 원칙 추가, hook 차단 메시지에 대안 안내 | site-verifier, deploy-ops, bash allowlist hooks | `git -C`·`npm --prefix`로 hook 차단 2회(verifier, deploy-ops) |
| 2026-12-06 | AWS 조회는 run_script 1회 1조회, 스크립트 내 대기 금지 | amplify-deploy-check | run_script 안 폴링 루프가 시간 초과로 결과 유실 |
| 2026-12-06 | 미리보기 기본 경로를 PR 미리보기(`pr-<번호>`)로, `dev` 푸시는 요청 시에만. deploy-ops가 PR 미리보기 주소 확인 가능 | site-orchestrator, amplify-deploy-check, deploy-ops hook, CLAUDE.md | 사용자가 `main` PR 미리보기를 켬 |
