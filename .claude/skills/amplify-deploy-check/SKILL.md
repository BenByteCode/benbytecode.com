---
name: amplify-deploy-check
description: "benbytecode.com 배포 확인·장애 진단 절차(읽기 전용). 푸시 후 Amplify job 추적, PR·dev/test 미리보기·프로덕션 응답·헤더·리다이렉트 확인, '빌드 실패', '변경이 안 보임', 'apex 리다이렉트 이상' 진단 시 사용한다. 빌드 전 검증(site-build-check)이나 Amplify 일반 설정·신규 구축(aws-amplify)에는 쓰지 않는다."
---

# 배포 확인·진단 절차

구성 원문은 `docs/deployment.md`에 있다. 이 스킬은 **확인 순서, 명령, 판정 기준**만 담는다. 모든 단계는 읽기 전용이다.

## 고정 값

| 항목 | 값 |
| --- | --- |
| Amplify 앱 / 리전 | `d3398yk51xv8lb` / `us-east-2` |
| 연결 브랜치 | `main`(프로덕션), `dev`, `test`(공개 미리보기) |
| PR 미리보기 | `main` 대상 PR마다 Amplify 브랜치 `pr-<PR 번호>`가 생기고 PR을 닫으면 삭제된다 |
| 미리보기 URL | `https://<branch>.d3398yk51xv8lb.amplifyapp.com` (PR은 `https://pr-<번호>.d3398yk51xv8lb.amplifyapp.com`) |
| 프로덕션 URL | `https://www.benbytecode.com` (apex는 Cloudflare가 301로 www에 보냄) |
| 프로덕션 원본 URL | `https://main.d3398yk51xv8lb.amplifyapp.com` — 같은 `main` 빌드를 Cloudflare를 거치지 않고 받는다 |
| 라우트 | `/`, `/projects/`, `/about/` (끝 `/` 없는 경로는 Amplify가 한 번 더 리다이렉트) |

## 1. 커밋 → job 찾기

AWS MCP `run_script`를 먼저 쓴다(Get/List/Describe만 허용):

```python
r = await call_boto3(service_name="amplify", operation_name="ListJobs", region_name="us-east-2",
                     params={"appId": "d3398yk51xv8lb", "branchName": "main", "maxResults": 5})
result = [{"id": j["jobId"], "status": j["status"], "commit": j["commitId"][:7],
           "msg": j.get("commitMessage", "")[:60], "start": str(j.get("startTime"))} for j in r["jobSummaries"]]
result
```

MCP가 없으면 CLI: `aws amplify list-jobs --region us-east-2 --app-id d3398yk51xv8lb --branch-name main --max-items 5`

- 전달받은 SHA와 `commitId`가 같은 job을 찾는다.
- PR 미리보기면 `branchName`에 `pr-<번호>`를 넣는다. PR을 연 직후에는 브랜치가 아직 없어 `NotFoundException`이 날 수 있으니, 2단계 규칙대로 다른 확인 뒤 다시 조회한다. 브랜치는 PR을 열 때 생기므로, PR 브랜치에 새 커밋을 푸시하면 같은 `pr-<번호>`에 job이 추가된다.
- 없으면: `git ls-remote origin <branch>`로 원격 HEAD가 그 SHA인지 확인한다. 원격에 없으면 푸시가 안 된 것이고, 원격에 있는데 job이 없으면 브랜치 연결이나 자동 빌드 설정 문제다(`GetBranch`의 `enableAutoBuild`).

## 2. job 상태 대기

- `PENDING`/`PROVISIONING`/`RUNNING`: **`run_script` 한 번에 조회 한 번만** 하고(`GetJob` 또는 `ListJobs`), 스크립트 안에서 `sleep`·반복문으로 기다리지 않는다. `run_script`에는 실행 시간 제한이 있어서, 안에서 기다리면 결과 대신 백그라운드 작업으로 넘어가 상태를 받지 못한다. 다시 조회하기 전에 `sleep 20`을 **단독 명령으로** 실행해 간격을 둔다. 20초보다 길게 잡지 않는다: hook은 20초까지 허용하고, Claude Code 런타임도 `sleep 30` 같은 긴 대기를 막는다. 상한은 **`sleep 20` 15번(약 5분)**이다. 이 에이전트는 현재 시각을 잴 수 없어서(`date` 불가) 시간 상한을 간격 × 횟수로 센다. 이 사이트의 빌드는 보통 1~2분이라 5분이면 충분하다. 간격 없이 횟수만 세면 빌드가 끝나기 전에 상한이 소진된다(PR #4 머지 확인이 빌드 종료 4초 전에 멈췄다). 상한에 닿으면 `BUILDING`으로 보고하고 멈춘다. 무한 대기는 리더와 사용자를 붙잡아 두기 때문이다.
- job이 `SUCCEED`가 되기 전의 응답은 증거로 쓰지 않는다. PR 미리보기는 첫 빌드가 끝나기 전에 Amplify 기본 "Welcome" 페이지를 200으로 보내고, 프로덕션은 이전 배포본을 보내기 때문이다.
- `FAILED`: `GetJob`(`jobId`)으로 단계(steps)별 상태와 `logUrl` 유무를 확인한다. 로그 URL은 서명된 임시 URL이니 보고서에 붙이지 말고 "콘솔 → 앱 → 브랜치 → 빌드 #N"으로 안내한다. 흔한 원인: `npm ci` 실패(lock 불일치), Astro 빌드 오류 → 로컬 `npm run build` 재현을 「사람이 할 조치」로 적는다.
- `SUCCEED`: 3단계로 간다.

## 3. 응답 확인

| 대상 | 명령 | 기대 |
| --- | --- | --- |
| 바뀐 페이지 | `curl -s -o /dev/null -w "%{http_code}\n" <URL>/<route>/` | `200` |
| 변경 반영 | `curl -s -H "Cache-Control: no-cache" <URL>/<route>/` 출력에서 바뀐 문구 Grep (파이프 금지이므로 출력 자체를 읽는다). `main`이면 아래 「www 응답은 Cloudflare가 바꾼다」에 따라 문구는 원본 URL에서 본다 | 문구 있음 |
| 프로덕션 엣지 | `curl -sI https://www.benbytecode.com/` | `server: cloudflare`, `via:`에 `CloudFront` |
| apex 리다이렉트 (main만) | `curl -s -o /dev/null -w "%{http_code} -> %{redirect_url}\n" https://benbytecode.com/about/` | `301 -> https://www.benbytecode.com/about/` |
| 전 라우트 (main만) | `/`, `/projects/`, `/about/` 각각 200 | 모두 200 |

### www 응답은 Cloudflare가 바꾼다 (`main`)

Cloudflare는 프록시하면서 HTML과 일부 파일을 바꿔서 보낸다. 그래서 빌드에 있는 문구가 www 응답에는 그대로 없을 수 있다.

| Cloudflare 기능 | www에서 보이는 모습 |
| --- | --- |
| Email Address Obfuscation | `mailto:` 링크와 이메일 문자열이 `/cdn-cgi/l/email-protection#…` 링크와 `[email protected]`로 바뀐다. 방문자 브라우저에서는 스크립트가 원래 주소로 되돌린다 |
| AI 크롤러 관리(managed robots.txt) | `/robots.txt` 앞에 Cloudflare 관리 블록(AI 크롤러 `Disallow`)이 붙고, 사이트의 줄은 그 뒤에 온다 |

- 바뀐 **문구**는 `job SUCCEED` 뒤에 **프로덕션 원본 URL**에서 확인한다. 같은 빌드 산출물이라 Cloudflare 변형이 없다.
- www에서는 상태 코드, 엣지 헤더(`server: cloudflare`, `via` CloudFront), `last-modified`가 이번 job 이후인지로 새 배포본이 나가는지 본다. 이메일이 바뀌는 변경이면 www에 `/cdn-cgi/l/email-protection`이 있는지만 본다.
- 원본에는 있는데 www에 없는 문구는 `DEPLOYED_BUT_STALE`로 판정하기 전에 위 표의 변형 흔적부터 찾는다. 왜냐하면 PR #12 확인에서 www에 `mailto:support@…`가 보이지 않았는데, 캐시가 아니라 이메일 난독화였기 때문이다. 변형을 캐시로 오판하면 필요 없는 캐시 비우기를 사람에게 시키게 된다.
- PR 미리보기(`pr-<번호>`)와 `dev`/`test`는 Cloudflare를 거치지 않아 이 절이 해당하지 않는다.

판정:
- job `SUCCEED` + 응답 기대값 충족 → `DEPLOYED`
- job `SUCCEED`인데 문구가 옛 것 → `DEPLOYED_BUT_STALE`. `cf-cache-status`, `age`, `x-cache` 헤더를 증거로 적고 「사람이 할 조치」에 "Cloudflare 대시보드 → Caching → Configuration → Purge Cache(URL 지정)"를 적는다.
- job `FAILED` → `FAILED`

## 3-1. AWS를 쓸 수 없을 때

AWS MCP 도구가 없으면(`Unknown tool`) CLI로 바꾼다. CLI도 인증 오류(`session has expired` 등)면 재시도하지 않고 아래로 판정한다. 확인을 멈추면 사용자가 로그인할 때까지 결과를 못 받지만, 빌드 결과는 GitHub과 응답에도 남기 때문이다.

| 대상 | job 상태 대신 볼 것 | 판정 |
| --- | --- | --- |
| PR 미리보기 `pr-<번호>` | `gh pr checks <번호>`의 `AWS Amplify Console Web Preview` 행: `pending`이면 `sleep 20` 뒤 다시(2단계와 같은 상한), `pass`/`fail` | `pass` + 3단계 응답 기대값 충족 → `DEPLOYED`, `fail` → `FAILED`(원인은 콘솔 확인을 사람에게) |
| `main` 프로덕션 | GitHub 체크가 없다. 3단계 응답의 `last-modified`가 머지 시각 이후이고 바뀐 문구가 보이는지 | 둘 다 맞으면 `DEPLOYED`, 아니면 `BUILDING` |

어느 경우든 보고서 「확인한 증거」에 "AWS 미사용: {대체 근거}"를 적고, 「사람이 할 조치」에 `aws login` 후 재확인 가능하다고 적는다.

## 4. 증상별 진단 (요청이 장애 진단일 때)

| 증상 | 먼저 볼 것 | 다음 |
| --- | --- | --- |
| 푸시했는데 빌드 없음 | 1단계 job 목록, `git ls-remote` | 기능 브랜치 푸시만으로는 빌드되지 않는다(정상). PR을 열었는데 `pr-<번호>`가 없으면 `GetBranch`(`main`)의 `enablePullRequestPreview`와 앱 브랜치 수(앱당 50개 한도) 확인 |
| 빌드 실패 | `GetJob` 단계 상태 | lock 불일치면 `package-lock.json` 커밋 여부 |
| 변경이 안 보임 | job 상태 → 원본 URL 응답 → 캐시 헤더 | 원본에도 없으면 빌드 문제, 원본에만 있으면 「www 응답은 Cloudflare가 바꾼다」의 변형인지 먼저 보고, 아니면 3단계 `DEPLOYED_BUT_STALE` 처리 |
| apex가 www로 안 감 | apex `curl -sI`의 `server`, `location` | `server: cloudflare`가 아니면 DNS가 Proxied가 아님. 맞으면 Redirect Rule `apex to www` 확인을 사람에게 요청 |
| 하위 페이지가 홈으로 보임 | `GetApp`의 `customRules` | `/<*>` → `/index.html` 규칙이 있으면 원인. 콘솔에서 삭제를 사람에게 요청 |

리다이렉트를 `amplify.yml`에 넣자는 결론은 내지 않는다. 빌드 스펙에 그런 키가 없어 무시되기 때문이다. 리다이렉트는 Cloudflare Redirect Rules 또는 Amplify 콘솔 Rewrites and redirects 중 **한 곳**에만 둔다.
