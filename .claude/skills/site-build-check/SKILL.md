---
name: site-build-check
description: "benbytecode.com 변경의 배포 전 검증 절차. npm run build 실행, dist/ 페이지·Tailwind CSS 생성 확인, JSON↔TS 인터페이스·레이아웃·amplify.yml 규칙 점검, Blocking/Recommended/Suggested 판정 시 사용한다. 소스 편집(site-content-update)이나 배포 후 확인(amplify-deploy-check)에는 쓰지 않는다."
---

# 빌드·규칙 검증 절차

이 리포에는 테스트·린터가 없다. 그래서 검증은 "빌드가 된다"에서 멈추지 않고 **산출물에 변경이 실제로 들어갔는지**까지 본다. 빌드는 성공해도 클래스가 빠지거나 데이터 필드가 무시되는 실패가 이 리포에서 실제로 일어나기 때문이다.

## 1. 범위 파악

```sh
git status
git diff --stat
git diff
```

바뀐 파일을 아래 「점검표」의 행과 맞춘다. 해당 없는 행은 건너뛴다.

검색은 Grep 도구가 있으면 그것을, 없으면 Bash `grep`을 쓴다(허용 목록에 있음. 파이프·리디렉션은 막혀 있으니 패턴을 따옴표로 감싸 한 번에 묻는다). 예:

```sh
grep -o -e '\.border-code-green\\/50' -e '\.text-code-green' dist/_astro/*.css
grep -rn 'code-green' src/
```

## 2. 빌드

```sh
npm run build
```

- 실패하면 첫 오류의 파일·줄·메시지를 Blocking으로 적고, 나머지 점검은 소스 기준으로만 한다.
- `node_modules`가 없어서 실패하면 코드 문제가 아니다 → 「환경」으로 보고하고 리더에게 `npm ci`를 요청한다.
- 출력 마지막의 `N page(s) built`를 기록한다. 페이지 수가 의도와 다르면(새 페이지 추가인데 그대로) Blocking.

## 3. 점검표

| # | 조건(바뀐 파일) | 확인 방법 | 실패 시 등급 |
| --- | --- | --- | --- |
| 1 | 항상 | 요청한 문구·데이터가 해당 `dist/**/index.html`에 있다 (Grep) | Blocking |
| 2 | `.astro`/`.json`에 `text-`, `bg-`, `border-` 등 새 클래스, 특히 `${...}`로 조립한 클래스 | `dist/_astro/*.css`에서 `\.클래스명` 검색. `/`와 `:`는 CSS에서 `\/`, `\:`로 이스케이프되어 있다 | 조립식 클래스 누락은 Blocking. 단, 이번 diff가 만든 누락만 |
| 3 | `team.json`의 `color`, 또는 `about.astro` | 모든 `color` 값이 `about.astro`의 `colorClasses` 키에 있고(없으면 조용히 code-blue로 보임), `border-<c>/50`, `text-<c>`, `hover:text-<c>` 세 클래스가 CSS에 있다. 클래스 이름을 `${...}`로 조립한 곳이 없다 | 새 값이면 Blocking. 기존 값의 누락은 「기존 문제」 |
| 4 | `src/data/*.json` 필드 추가·이름 변경 | 해당 페이지의 `interface`와 (projects면) `ProjectCard.astro`의 `Props`·전달부에 같은 필드가 있다 | Blocking |
| 5 | 새 색상 사용 | `src/styles/global.css` `@theme`에 `--color-<name>`이 있다. `tailwind.config.js`만 고쳤다면 효과 없음 | Blocking |
| 6 | `src/pages/*.astro` 추가 | `Layout`으로 감쌌고 `<main class="flex-grow ...">`가 있다. 내비 노출이 의도면 `Header.astro`의 `links`에 있다 | 레이아웃 누락 Blocking, 내비 누락 Recommended |
| 7 | `amplify.yml` | 리다이렉트/rewrite 키가 없다. `/<*>` → `/index.html` 규칙이 어디에도 없다 | Blocking (조용히 무시되거나 사이트가 깨짐) |
| 8 | `package.json` | `package-lock.json`도 같이 바뀌었다 | Blocking (Amplify `npm ci` 실패) |
| 9 | `public/` 자산 추가·참조 | 참조 경로의 파일이 `dist/`에 복사되어 있다. 새 이미지는 `file <경로>`로 형식과 픽셀 크기가 용도(파비콘 32x32, apple-touch-icon 180x180 등)와 맞는지 본다. 지운 자산을 가리키는 참조가 `dist/`에 남지 않았다 | Blocking |
| 10 | 연락처·외부 링크 | 요청 원문의 값과 글자 단위로 같다 | Blocking |
| 11 | 접근성·일관성 | 이미지 `alt`, 외부 링크 `rel="noopener noreferrer"`, `<Name />` 제목 모티프 | Recommended/Suggested |

## 4. 판정

- Blocking 0건 → `verify PASS`
- Blocking 1건 이상 → `verify NEEDS_FIX: Blocking N건`
- 환경 문제로 빌드 불가 → `verify blocked: 환경 - {요약}`

보고서 형식은 site-verifier 에이전트 정의의 「입출력 프로토콜」을 따른다. 「확인한 증거」에는 실행 명령, `N page(s) built` 줄, 찾은/못 찾은 CSS 클래스를 그대로 적는다. 증거가 없는 PASS는 다음 단계(푸시)를 정당화하지 못하기 때문이다.
