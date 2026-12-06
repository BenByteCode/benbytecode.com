# 배포 (Deployment)

benbytecode.com이 어떻게 빌드되고 서비스되는지 정리한 문서예요.
마지막 확인: 2026-12-06 (Amplify 빌드 #11, 커밋 `8cf0eca`)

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
Amplify CloudFront (CDN, Amplify 관리형 WAF 연결)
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
| 방화벽 | Amplify가 만든 WAF Web ACL 연결됨 |
| 리다이렉트 규칙 (`customRules`) | 없음 |

- 앱 수준의 `enableBranchAutoBuild: false`는 새로 생기는 브랜치에 대한 기본값이에요. `main`의 자동 빌드와는 관계없어요.
### 연결된 브랜치

| 브랜치 | 용도 | 자동 빌드 | 주소 |
|---|---|---|---|
| `main` | 프로덕션 | 켜짐 | `https://www.benbytecode.com` |
| `dev` | 미리보기 | 켜짐 | `https://dev.d3398yk51xv8lb.amplifyapp.com` |
| `test` | 미리보기 | 켜짐 | `https://test.d3398yk51xv8lb.amplifyapp.com` |

- `dev`와 `test`도 푸시하면 각자의 `amplifyapp.com` 주소로 자동 배포돼요. 프로덕션 도메인에는 영향이 없어서, 바뀐 내용을 미리 확인할 때 쓸 수 있어요.
- 미리보기 주소에는 비밀번호(Basic Auth)가 없어요. 주소를 아는 사람은 누구나 볼 수 있어요.
- 위 세 개 외의 브랜치는 Amplify에 연결되어 있지 않아서, 푸시해도 배포되지 않아요.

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
