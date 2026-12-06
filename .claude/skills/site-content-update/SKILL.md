---
name: site-content-update
description: "benbytecode.com 소스 편집 절차. 프로젝트·팀원 JSON 추가/수정, 페이지·컴포넌트 문구와 레이아웃 변경, Tailwind v4 색상·클래스 추가, 새 페이지·내비 링크 추가 시 사용한다. 빌드 검증(site-build-check)이나 배포 확인(amplify-deploy-check)에는 쓰지 않는다."
---

# 사이트 편집 절차

이 리포의 규칙 원문은 `CLAUDE.md`에 있다. 이 스킬은 **편집할 때 밟는 순서**와 놓치기 쉬운 짝(같이 고쳐야 하는 파일)만 담는다.

## 1. 변경 유형별 "같이 고칠 파일"

| 변경 | 1차 파일 | 같이 확인할 파일 | 왜 |
| --- | --- | --- | --- |
| 프로젝트 추가·수정 | `src/data/projects.json` | (필드 추가 시) `src/pages/projects.astro`의 `interface Project`, `src/components/ProjectCard.astro`의 `Props`와 전달부 | JSON 형태를 페이지·컴포넌트가 각각 선언한다. 한쪽만 바꾸면 필드가 조용히 무시된다 |
| 팀원 추가·수정 | `src/data/team.json` | `src/pages/about.astro`의 `interface TeamMember`, **`color` 값** (2절) | `color`로 클래스 이름을 런타임에 조립한다 |
| 새 테마 색 | `src/styles/global.css`의 `@theme` (`--color-<name>: #hex;`) | 없음 | `tailwind.config.js`는 로드되지 않는다. 거기 넣으면 아무 효과가 없다 |
| 새 페이지 | `src/pages/<route>.astro` | `src/components/Header.astro`의 `links` 배열 | 내비는 `links` 하나로 데스크톱·모바일을 함께 그린다 |
| 이미지·파비콘 | `public/images/` | 참조하는 `.astro`의 경로(`/images/...`) | `public/`은 루트 경로로 그대로 서비스된다 |

## 2. 색상 클래스(`about.astro`의 `color`) 규칙

Tailwind는 **소스 텍스트에 완전한 클래스 이름이 있어야** CSS를 만든다. 그래서 `` `border-${member.color}/50` ``처럼 조립한 클래스는 CSS가 빠질 수 있다(실제로 `border-code-green/50`이 빠져 카드 테두리가 회색으로 나온 적이 있다).

`about.astro`는 이를 막으려고 `colorClasses` 매핑(`color` → `{ border, text, hoverText }` 완전한 문자열)을 쓴다.
- `team.json`에 **새 `color` 값**을 쓰면 `colorClasses`에도 같은 키로 세 클래스를 추가한다. 빠뜨리면 빌드는 성공하고 조용히 `code-blue`로 보이기 때문에 놓치기 쉽다.
- 새 색이 `@theme`에 없으면 1절 「새 테마 색」도 함께 한다.
- 다른 파일에서도 클래스를 조립하지 않는다. 같은 방식(완전한 문자열 매핑)을 쓴다. 구조상 어렵다면 `global.css`에 safelist를 둔다(Tailwind v4.1+): `@source inline("{hover:,}text-code-{blue,green}");`
- 편집자는 보고서 「검증자가 특히 볼 곳」에 추가·변경한 클래스 목록을 적는다. site-verifier가 `dist/_astro/*.css`에서 실제 생성 여부를 확인한다.

## 3. 페이지 골격

새 페이지는 기존 `projects.astro`를 본보기로 삼는다.

```astro
---
import Layout from '../layouts/Layout.astro';
---
<Layout title="{Page} - BenByteCode">
  <main class="flex-grow container mx-auto px-6 py-20">
    <h1 class="text-4xl font-bold text-center mb-12">
      <span class="text-code-blue">&lt;</span>
      <span class="text-gray-100">{Page}</span>
      <span class="text-code-blue"> /&gt;</span>
    </h1>
  </main>
</Layout>
```

- `<main class="flex-grow">`가 없으면 짧은 페이지에서 푸터가 화면 중간으로 올라온다(Layout이 `min-h-screen flex flex-col`).
- 사이트는 다크 전용이다. 배경 `bg-gray-800/900`, 본문 `text-gray-400`, 강조 `text-code-*`를 쓴다.

## 4. 데이터 값 규칙

- `liveUrl`이 아직 없으면 `"#"`. 버튼이 "In Development"로 바뀐다. 빈 문자열은 쓰지 않는다(링크가 현재 페이지로 간다).
- 이메일·전화·URL은 **요청에 있는 값만** 쓴다. 없으면 멈추고 묻는다. 프로덕션에 지어낸 연락처가 나가면 안 되기 때문이다.
- JSON은 2칸 들여쓰기, 기존 키 순서를 유지한다. diff가 작아야 검토가 쉽다.

## 5. 손대지 않는 것

`amplify.yml`(리다이렉트 키 없음. 넣어도 무시됨), `tailwind.config.js`(로드 안 됨), `package*.json`(lock 불일치 시 Amplify `npm ci` 실패). 필요하면 보고서의 「범위 밖 필요 변경」으로 넘긴다.
