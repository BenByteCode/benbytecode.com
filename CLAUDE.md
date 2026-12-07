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
- **DNS and edge:** Cloudflare sits in front of Amplify (proxied DNS for `benbytecode.com` and `www`). The apex → `www` 301 is handled by a Cloudflare Redirect Rule, not by Amplify. Cloudflare also rewrites some responses (Email Address Obfuscation turns `mailto:` links into `/cdn-cgi/l/email-protection` links; managed robots.txt prepends an AI-crawler block), so to see the raw build output use the Amplify origin `https://main.d3398yk51xv8lb.amplifyapp.com`. Mail for the domain goes through Cloudflare Email Routing (`support@` → the company Gmail).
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
| 2026-12-07 | 빌드 대기 상한을 간격 없는 10회에서 `sleep 20` × 15회(약 5분)로, 재조회 사이 단독 `sleep`(20초 이하) 허용. SUCCEED 전 응답은 증거 제외 | amplify-deploy-check, deploy-ops hook | 재조회 10회를 1분 30초에 소진해 PR #4 머지 확인이 빌드 종료 4초 전에 멈춤 |
| 2026-12-07 | "명령은 한 번에 하나씩"(파이프·`;`·`for`·리디렉션·파일 저장 금지)을 리포 루트 원칙과 합치고, hook 거부 메시지에 대안 안내 | site-verifier, deploy-ops, bash allowlist hooks | 파이프·`;`·`for`·`curl -o` 차단 반복(PR #3·#4·#5·#7 확인) |
| 2026-12-07 | 바이너리 자산은 리더가 `public/`에 준비하고 출처를 보드에 기록, 자료는 `Inbox/` 먼저 확인. 검증 체크리스트에 이미지 형식·크기, verifier hook에 `file` 허용 | site-orchestrator, site-build-check, verifier hook | site-editor가 이미지를 만들 수 없어 리더가 처리(PR #5·#7), 검증자는 `file`이 막혀 PNG 크기 미확인 |
| 2026-12-07 | AWS를 쓸 수 없을 때(도구 없음·인증 만료) `gh pr checks`·`last-modified`로 판정을 이어 감, deploy-ops hook에 `gh pr checks <n>` 허용 | amplify-deploy-check, deploy-ops, site-orchestrator, deploy-ops hook | AWS 세션 만료·MCP 도구 소실로 deploy-ops가 멈춤, 리더가 GitHub 체크로 대신 확인(PR #5·#7) |
| 2026-12-07 | 편집 보고서를 파일로 못 쓰면 본문으로 반환하고 리더가 저장 | site-editor, site-orchestrator | site-editor가 런타임 지시로 `01_editor_changes.md`를 쓰지 않음(PR #7) |
| 2026-12-07 | 편집 보고서를 site-verifier·deploy-ops처럼 항상 마지막 메시지 본문으로 반환하고 리더가 `01_editor_changes.md`로 저장(재작업은 리더가 `## 재작업 N회차`로 덧붙임). editor hook에서 `_workspace/` 쓰기 권한 제거 | site-editor, site-orchestrator, editor-path-guard hook | 런타임이 서브에이전트의 보고서 파일 쓰기를 막아 대체 경로(본문 반환)가 기본이 됨(PR #7·#10·#11·#14 본문, #12만 파일). 경로를 하나로 통일 |
| 2026-12-07 | `main` 확인 시 문구는 Amplify 원본(`main.d3398yk51xv8lb.amplifyapp.com`)에서, www는 상태·헤더·`last-modified`로. www에 문구가 없으면 STALE 판정 전에 Cloudflare 변형(이메일 난독화, managed robots.txt)부터 확인 | amplify-deploy-check, deploy-ops, docs/deployment.md, CLAUDE.md Deployment | PR #12 프로덕션 확인에서 www의 `mailto:`가 `/cdn-cgi/l/email-protection`으로 바뀌어 문구 확인이 원본 우회로 이뤄짐. 캐시로 오판하면 불필요한 캐시 비우기를 사람에게 요청하게 됨 |
