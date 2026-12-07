# 배포 (Deployment)

benbytecode.com이 어떻게 빌드되고 서비스되는지 정리한 문서예요.
마지막 확인: 2026-12-06 (Amplify 빌드 #13, 커밋 `5831b87`)

## 요약

- `main` 브랜치에 푸시하면 **바로 프로덕션에 배포**돼요. 별도 배포 명령은 없어요.
- 빌드와 호스팅은 **AWS Amplify Hosting**이, DNS와 apex → www 리다이렉트는 **Cloudflare**가 맡아요.
- 서버 없이 정적 HTML/CSS/이미지만 배포하는 정적 사이트예요 (Astro static build).

## 전체 흐름

```
개발자: git push origin main
   │
   ▼
GitHub (BenByteCode/benbytecode.com)
   │  웹훅
   ▼
AWS Amplify Hosting  ── 앱 d3398yk51xv8lb, 리전 us-east-2
   │  amplify.yml 실행
   │    preBuild : npm ci
   │    build    : npm run build   → dist/
   │  dist/ 를 배포
   ▼
Amplify CloudFront (CDN)
   ▲
   │  프록시
Cloudflare (DNS + 프록시)
   │  benbytecode.com/*  ──301──▶  www.benbytecode.com/*
   ▼
방문자
```

응답 헤더에서 이 구조를 확인할 수 있어요. `server: cloudflare`와 `via: ... (CloudFront)`가 함께 보여요.

## 1. Amplify Hosting

| 항목 | 값 |
|---|---|
| 앱 이름 / ID | `benbytecode.com` / `d3398yk51xv8lb` |
| 리전 | `us-east-2` |
| 연결 저장소 | `https://github.com/BenByteCode/benbytecode.com` |
| 프로덕션 브랜치 | `main` (stage `PRODUCTION`, 자동 빌드 켜짐) |
| 감지된 프레임워크 | Astro |
| 빌드 머신 | `STANDARD_8GB` |
| 기본 도메인 | `d3398yk51xv8lb.amplifyapp.com` |
| 방화벽 | 없음 (2026-12-07에 Amplify WAF 연결 해제, Web ACL 삭제. 앞단 보호는 Cloudflare) |
| 리다이렉트 규칙 (`customRules`) | 없음 |

- 앱 수준의 `enableBranchAutoBuild: false`는 새로 생기는 브랜치에 대한 기본값이에요. `main`의 자동 빌드와는 관계없어요.
### 연결된 브랜치

| 브랜치 | 용도 | 자동 빌드 | 주소 |
|---|---|---|---|
| `main` | 프로덕션 | 켜짐 | `https://www.benbytecode.com` |
| `dev` | 미리보기 | 켜짐 | `https://dev.d3398yk51xv8lb.amplifyapp.com` |
| `test` | 미리보기 | 켜짐 | `https://test.d3398yk51xv8lb.amplifyapp.com` |
| `pr-<번호>` | PR 미리보기 | PR을 열면 자동 | `https://pr-<번호>.d3398yk51xv8lb.amplifyapp.com` |

- `dev`와 `test`도 푸시하면 각자의 `amplifyapp.com` 주소로 자동 배포돼요. 프로덕션 도메인에는 영향이 없어서, 바뀐 내용을 미리 확인할 때 쓸 수 있어요.
- 미리보기 주소에는 비밀번호(Basic Auth)가 없어요. 주소를 아는 사람은 누구나 볼 수 있어요.
- `main` 대상 PR을 열면 Amplify가 `pr-<번호>` 브랜치를 만들어 미리보기로 배포하고, PR을 닫으면 지워요(2026-12-06에 켬). PR 미리보기는 앱당 브랜치 할당량(50개)을 쓰므로 다 쓴 PR은 닫아 주세요.
- 그 밖의 브랜치는 Amplify에 연결되어 있지 않아서, 푸시만 해서는 배포되지 않아요.

### 빌드 스펙 (`amplify.yml`)

저장소 루트의 `amplify.yml`이 콘솔에 저장된 빌드 스펙보다 우선해요.

```yaml
version: 1
frontend:
  phases:
    preBuild:
      commands:
        - npm ci           # package-lock.json 기준 설치
    build:
      commands:
        - npm run build    # astro build → dist/
  artifacts:
    baseDirectory: dist
    files:
      - '**/*'
  cache:
    paths:
      - node_modules/**/*
```

`npm ci`를 쓰므로 의존성을 바꿨다면 `package-lock.json`도 함께 커밋해야 해요. 그렇지 않으면 빌드가 실패해요.

## 2. 도메인과 Cloudflare

- `benbytecode.com`의 DNS는 Cloudflare에 있고, apex와 `www` 모두 **Proxied(주황 구름)** 상태예요.
- Amplify 도메인 설정에는 apex와 `www`가 모두 `main`에 연결되어 있어요. `www`는 verified, apex는 `verified: false`예요. apex 요청은 아래 리다이렉트 규칙에서 처리되므로 지금 동작에는 문제가 없어요.

### apex → www 리다이렉트 (Cloudflare Redirect Rule)

Cloudflare 대시보드 → `benbytecode.com` → **Rules → Redirect Rules**

| 항목 | 값 |
|---|---|
| Rule name | `apex to www` |
| 조건 | Wildcard pattern, Request URL `https://benbytecode.com/*` |
| Target URL | `https://www.benbytecode.com/${1}` |
| Status code | 301 |
| Preserve query string | 켜짐 |

`http://` 요청은 Cloudflare가 먼저 `https://`로 보낸 뒤 위 규칙이 `www`로 보내요. 끝에 `/`가 없는 경로는 Amplify가 `/about` → `/about/`처럼 한 번 더 리다이렉트해요. 최종 응답은 모두 200이에요.

### Cloudflare가 응답을 바꾸는 설정

프록시를 거치는 `www` 응답은 빌드 결과와 똑같지 않아요. 2026-12-07에 확인한 것:

- **Email Address Obfuscation (켜짐):** HTML 안의 이메일 주소를 `[email protected]`와 `/cdn-cgi/l/email-protection#…` 링크로 바꿔서 보내요. 방문자 브라우저에서는 Cloudflare 스크립트가 원래 주소로 되돌려서 보이고 눌러져요. 스팸 수집기를 막아 주니 켜 두는 게 좋아요. 대신 `curl`로 www를 보면 `mailto:`가 안 보여요.
- **AI 크롤러 관리:** `/robots.txt` 앞에 Cloudflare가 관리하는 블록(AI 학습용 크롤러 `Disallow`)을 붙여요. 사이트의 `robots.txt` 줄은 그 뒤에 그대로 있고, 일반 검색 크롤러는 막지 않아요.

빌드 결과 그대로를 보려면 `https://main.d3398yk51xv8lb.amplifyapp.com`(Amplify 원본)을 봐요.

## 3. 주의사항

- **리다이렉트는 `amplify.yml`에 쓰지 않아요.** 빌드 스펙에는 리다이렉트 키가 없어서 넣어도 조용히 무시돼요. 예전에 있던 `customRedirects` 블록은 이 이유로 삭제했어요 (커밋 `8cf0eca`).
  - 리다이렉트가 필요하면 Cloudflare Redirect Rules, 또는 Amplify 콘솔의 **Hosting → Rewrites and redirects**에 설정해요. 같은 규칙을 두 곳에 중복으로 두지 않아요.
- **SPA용 `/<*>` → `/index.html` (200) 규칙을 넣지 않아요.** 이 사이트는 페이지별 HTML이 있는 멀티 페이지 정적 사이트라서, `/projects/`나 `/about/`에서도 홈 화면이 보이게 될 수 있어요.
- **`main` 푸시는 곧 프로덕션 배포예요.** 푸시 전에 로컬에서 `npm run build`가 성공하는지 확인해요.

## 4. 배포 절차

```sh
npm run build          # 로컬에서 빌드 확인
npm run preview        # (선택) dist/ 결과를 로컬에서 확인
git push origin dev    # (선택) 미리보기 주소에서 먼저 확인
git push origin main   # 프로덕션 자동 배포 시작
```

## 5. 배포 확인

AWS CLI(`brew install awscli`, 로그인은 `aws login`)로 읽기 전용 조회를 할 수 있어요.

```sh
# 최근 빌드 목록 (상태: RUNNING / SUCCEED / FAILED)
aws amplify list-jobs --region us-east-2 --app-id d3398yk51xv8lb \
  --branch-name main --max-items 5 \
  --query 'jobSummaries[].{id:jobId,status:status,commit:commitId,msg:commitMessage}' \
  --output table

# 앱 전체 설정 (빌드 스펙, 리다이렉트 규칙 등)
aws amplify get-app --region us-east-2 --app-id d3398yk51xv8lb

# 도메인 연결 상태
aws amplify list-domain-associations --region us-east-2 --app-id d3398yk51xv8lb
```

사이트 응답 확인:

```sh
# www 페이지는 200
curl -s -o /dev/null -w "%{http_code}\n" https://www.benbytecode.com/about/

# apex는 www로 301 (경로·쿼리 유지)
curl -s -o /dev/null -w "%{http_code} -> %{redirect_url}\n" https://benbytecode.com/about/
```

## 6. 문제 해결

| 증상 | 확인할 곳 |
|---|---|
| 푸시했는데 빌드가 안 돎 | `list-jobs`에 새 job이 있는지, 푸시한 브랜치가 Amplify에 연결된 브랜치(`main`, `dev`, `test`)인지 |
| 빌드 실패 (`FAILED`) | Amplify 콘솔 → 앱 → `main` → 해당 빌드 로그. 흔한 원인은 `npm ci` 실패(lock 파일 불일치)나 Astro 빌드 오류이고, 로컬 `npm run build`로 재현해요 |
| 배포는 성공했는데 변경이 안 보임 | Cloudflare·CloudFront 캐시. 강력 새로고침 후 확인하고, 필요하면 Cloudflare에서 캐시를 비워요 |
| apex 주소가 www로 안 넘어감 | Cloudflare Redirect Rule이 켜져 있는지, apex DNS 레코드가 Proxied인지 |

## 7. 호스팅 선택 리뷰와 향후 방향

작성: 2026-12-06. Cloudflare + AWS Amplify 구성을 처음 정한 지 약 1년 뒤에 돌아본 기록이에요.

### 처음 결정할 때

결정 이유는 따로 기록되어 있지 않아요. git 기록으로 알 수 있는 것은 다음과 같아요.

- 2025-11-02에 Astro 프로젝트를 만들고, 다음 날 `amplify.yml`을 추가했어요. 처음부터 Amplify를 쓸 생각이었던 것으로 보여요.
- 그 뒤 `amplify.yml`을 고치고 되돌린 커밋이 10개 넘게 이어져요. 대부분 리다이렉트를 빌드 스펙에 넣으려던 시도였고, 빌드 스펙에는 그런 키가 없어 효과가 없었어요(3절 참고, `8cf0eca`에서 정리).

### 지금 구성 평가

**잘 되고 있는 점**

- `main`에 푸시하면 바로 배포되고, `dev`/`test`에는 브랜치별 미리보기 주소가 있어요.
- 빌드가 1~2분이면 끝나고 안정적이에요. 2026-12-06 기준 최근 빌드는 모두 `SUCCEED`예요.
- 정적 사이트라 서버 운영 부담이 없어요.

**정적 페이지 3개짜리 사이트에는 과한 점**

| 항목 | 내용 |
|---|---|
| CDN이 두 겹 | 방문자 → Cloudflare(프록시) → Amplify CloudFront 순서로 거쳐요. Cloudflare는 HTML을 캐시하지 않아서(`cf-cache-status: DYNAMIC`) 실제로는 DNS와 apex → www 리다이렉트만 하고 있어요. 반대로 "변경이 안 보임" 문제가 생기면 캐시를 두 곳에서 봐야 해요. |
| 관리할 곳이 둘 | 리다이렉트를 어디에 둘지(Cloudflare 또는 Amplify 콘솔) 매번 정해야 하고, 대시보드도 두 개예요. Amplify 쪽 apex 도메인은 `verified: false`로 남아 있어요. |
| ~~비용~~ | 2026-11 청구액 $23.54 중 $23.02가 WAF 관련이었어요(Amplify 방화벽 요금 $15, Web ACL $5, 규칙 3개 $3, 요청 $0.02). 호스팅 자체는 $0.01이었어요. 2026-12-07에 WAF를 해제해서 해결했어요. |
| ~~PR 미리보기 꺼짐~~ | 2026-12-06에 `main`의 PR 웹 미리보기를 켜서 해결했어요. |

**결론:** 잘못된 선택은 아니에요. 잘 동작하고 있고, 나중에 AWS 백엔드를 붙일 여지도 있어요. 다만 지금 사이트 규모에서는 같은 일을 하는 계층이 겹쳐서, 필요 이상으로 복잡하고 비용이 나갈 수 있어요.

### 다른 선택지

| 선택지 | 맞는 경우 | 장점 | 단점 |
|---|---|---|---|
| **Cloudflare Workers + 정적 에셋** | 백엔드 없는 정적 사이트를 계속 유지할 때 | DNS가 이미 Cloudflare에 있어서 계층이 하나로 줄어요. 정적 에셋 요청은 무료이고 횟수 제한이 없어요. Git 연동 빌드(Workers Builds)가 PR마다 미리보기 URL을 댓글로 달아 줘요. Astro 정적 빌드는 `wrangler.jsonc`에 `assets.directory: "./dist"`만 두면 돼요. Cloudflare도 새 프로젝트에는 Pages보다 Workers를 권장해요. | 옮기는 작업(설정, DNS 전환, 확인)이 한 번 필요해요. Amplify에서 쓰던 `dev`/`test` 고정 미리보기 주소는 다시 만들어야 해요. |
| **현 구성 유지 + 정리** | 이 사이트에 AWS 백엔드(로그인, API, DB)를 붙일 계획이 있을 때 | 지금 흐름을 그대로 써요. Amplify의 백엔드 기능을 쓸 수 있어요. | 위 「과한 점」이 남아요. 아래 단기 개선으로 일부 줄일 수 있어요. |
| Vercel / Netlify | Cloudflare를 쓰지 않는 경우 | 기능은 비슷해요. | 이미 Cloudflare를 쓰고 있어서 옮길 이유가 약해요. |
| GitHub Pages | 최대한 단순하게 가고 싶을 때 | 무료이고 설정이 거의 없어요. | 브랜치·PR 미리보기가 없어요. |

### 추천 방향

**1단계: 지금 할 일 (현 구성 유지, 콘솔에서 작업)**

1. ✅ **AWS 실제 비용 확인.** (2026-12-07 완료, 아래 결정 기록 참고) Billing → Cost Explorer에서 Amplify와 WAF의 최근 3개월 비용을 봐요. 2단계를 판단할 가장 중요한 근거예요.
2. ✅ **Amplify PR 웹 미리보기 켜기.** (2026-12-06 완료) Amplify 콘솔에서 앱을 열고 미리보기(Previews) 설정에서 `main` 브랜치를 대상으로 켜요. GitHub 앱 설치를 요청할 수 있어요. 리포가 public이지만 이 앱은 IAM 서비스 역할이 없는 정적 앱(`WEB`)이라 켤 수 있어요. 미리보기는 브랜치 할당량(앱당 50개)을 쓰므로 PR을 닫아 주세요.
3. ✅ **WAF 필요성 검토.** (2026-12-07 해제) 1에서 비용이 의미 있게 나오면, Cloudflare가 앞단에서 보호하고 있으니 Amplify WAF를 계속 둘지 정해요.

**2단계: 조건이 맞으면 Cloudflare 단일 구성으로 이전**

다음 둘 다 해당하면 Cloudflare Workers 정적 에셋으로 옮기는 것을 추천해요.

- 이 사이트에 AWS 백엔드를 붙일 계획이 없어요.
- 1단계에서 확인한 AWS 비용이 매달 나가고 있거나, 두 곳을 관리하는 부담이 계속 생겨요.

이전할 때는 먼저 `*.workers.dev` 주소로 배포해 세 페이지와 이미지를 확인해요. 그다음 커스텀 도메인을 Worker로 옮기고, apex → www 리다이렉트 규칙이 그대로 동작하는지 확인한 뒤 Amplify 앱을 정리해요. 옮기기 전에 Cloudflare 요금과 한도를 최신 문서로 다시 확인해요.

**결정은 기록으로 남겨요.** 어느 쪽으로 정하든 날짜, 근거(비용 수치, 백엔드 계획), 결론을 이 절 아래에 짧게 추가해요. 이번처럼 1년 뒤에 같은 고민을 처음부터 다시 하지 않기 위해서예요.

| 날짜 | 결정 | 근거 |
|---|---|---|
| 2026-12-06 | 리뷰 작성, 결정 보류 | 동작에 문제 없음. 1단계(비용·백엔드 계획 확인) 후 결정 |
| 2026-12-07 | Amplify WAF 해제, Web ACL 삭제. 호스팅은 Amplify 유지 | 2026-11 AWS 청구 $23.54 중 WAF 관련 $23.02, 호스팅 $0.01(전송 0.09GB). 앞단에 Cloudflare 프록시가 있고 정적 사이트라 WAF가 막을 대상이 거의 없음. 해제 후 AWS 비용은 호스팅 월 약 $0.01(Route 53 영역도 아래처럼 삭제). 이전(2단계)은 비용 근거가 사라졌으므로, AWS 계정을 정리하고 싶을 때만 검토(후보: Cloudflare Workers, 앱과 같은 Google 콘솔을 원하면 Firebase Hosting 별도 프로젝트) |
| 2026-12-07 | Route 53 호스팅 영역 `benbytecode.com` 삭제 | 월 $0.50. 도메인 네임서버가 Cloudflare라 조회되지 않았고, 이 계정에 등록된 도메인도 없음. 인증서 검증 CNAME은 Cloudflare에서 응답함. 삭제 후 사이트·리다이렉트·검증 레코드 정상 확인 |
