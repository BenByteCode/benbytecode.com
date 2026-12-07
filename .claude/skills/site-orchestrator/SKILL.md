---
name: site-orchestrator
description: "benbytecode.com 사이트 변경·배포를 조율한다. 프로젝트·팀원·문구 추가/수정, 페이지·스타일 변경, 빌드 확인, 사이트 변경의 기능 브랜치 PR·PR 미리보기, 머지 후 배포 확인, '배포 안 됨/빌드 실패/변경이 안 보임' 진단 요청에 사용한다. 다시 실행, 수정, 보완, 검증만 다시, 배포 확인만 다시 같은 후속 요청에도 사용한다. 이미 있는 변경으로 PR만 열 때는 pr 스킬, 단순 질문은 직접 답한다."
---

# benbytecode.com 오케스트레이터

변경 → 검증 → (사용자 승인) → 기능 브랜치 PR → (사용자 머지 후) 배포 확인을 잇는다. 리더(메인 세션)는 작업을 나누고, 결과를 모으고, 사용자 승인을 받고, git 브랜치·커밋·푸시·PR을 한다. 사이트 소스를 직접 고치지 않는다. 왜냐하면 편집자와 검증자를 분리해야 같은 맹점이 그대로 프로덕션에 나가지 않기 때문이다.

## 실행 모드: 서브에이전트 위임 (+ 편집자 재호출)

| 단계 | 모드 | 이유 |
| --- | --- | --- |
| 편집 | `site-editor` 서브에이전트. 재작업은 같은 에이전트 ID로 `SendMessage` | 재작업 시 앞서 읽은 코드 맥락을 유지하면 수정이 빠르다 |
| 검증 | `site-verifier`를 **매번 새로** 실행 | 이전 판단에 끌려가지 않는 독립 검증이 목적 |
| 배포 확인 | `deploy-ops` 단발 실행 | 결과만 필요하고 피드백 루프가 없다 |

이 런타임의 `Agent`에는 `name` 매개변수가 없을 수 있다. 실행 결과로 받은 에이전트 ID를 `_workspace/tasks.md`에 적고, 그 ID로 `SendMessage`한다. `TaskCreate` 같은 작업 목록 도구는 쓰지 않는다(없어도 동작하도록 파일 보드가 기준).

## 에이전트 구성

| 에이전트 | `subagent_type` | 입력 | 산출물 |
| --- | --- | --- | --- |
| site-editor | `site-editor` | 사용자 요청 원문 / 검증 Blocking | 소스 변경 + 보고서 본문 → 리더가 `_workspace/01_editor_changes.md`로 저장(재작업은 같은 파일에 `## 재작업 N회차`로 덧붙임) |
| site-verifier | `site-verifier` | 요청 원문 + `01_editor_changes.md` 경로 | 보고서 본문 → 리더가 `_workspace/02_verifier_report.md`(재검증은 `02_verifier_report_r{N}.md`)로 저장 |
| deploy-ops | `deploy-ops` | 브랜치, 커밋 SHA, 확인할 경로·문구 / 장애 증상 | 보고서 본문 → 리더가 `_workspace/03_deploy_report_{branch}.md`로 저장(미리보기와 프로덕션을 둘 다 확인하면 파일이 둘) |

## 작업 절차

### 0단계: 요청 분류와 기존 작업 확인

요청을 하나로 분류한다.

| 분류 | 예 | 시작 단계 |
| --- | --- | --- |
| A. 변경 | "프로젝트 추가해줘", "About 문구 바꿔줘" | 1단계 |
| B. 검증만 | "지금 변경 빌드 확인해줘" | 3단계 |
| C. 배포 확인·진단만 | "배포 잘 됐어?", "변경이 안 보여" | 5단계 |
| D. 단순 질문 | "Amplify 앱 ID가 뭐야?" | 하네스 없이 직접 답한다 |

`_workspace/tasks.md`가 있으면 읽는다.
- 같은 작업의 후속("방금 거 문구만 다시", "검증만 다시")이면 표의 상태를 이어서 해당 단계부터 한다. `site-editor` ID가 있으면 재사용한다.
- 다른 새 작업이면 기존 `_workspace/0*_*.md`와 `tasks.md`를 `_workspace/_prev/`로 옮기고 새로 시작한다(`00_harness_analysis.md`, `99_*`는 그대로 둔다).

### 1단계: 준비

1. `git status`로 작업 트리가 깨끗한지, 현재 브랜치가 무엇인지 확인한다. 사용자의 미커밋 변경이 있으면 섞이지 않게 먼저 알리고 어떻게 할지 묻는다. 왜냐하면 나중에 그 변경까지 함께 커밋·배포될 수 있기 때문이다.
2. **기능 브랜치를 만든다.** 현재 브랜치가 `main`이면 `git fetch origin`으로 최신화하고 `origin/main`과 같은지 확인한 뒤 `git switch -c feature/<짧은-요약>`. 편집 전에 만드는 이유는 커밋이 `main`에 쌓일 여지를 처음부터 없애기 위해서다(`main` 푸시 = 프로덕션 배포). 같은 작업의 후속이면 기존 기능 브랜치를 그대로 쓴다.
3. 요청에 사실 정보(URL, 이메일, 이름)가 빠졌으면 이 단계에서 사용자에게 묻는다. 사용자가 자료를 두는 `Inbox/`(git 제외)를 먼저 본다.
4. **편집자 도구로 만들 수 없는 자산은 리더가 준비한다.** 이미지·아이콘 같은 바이너리 파일은 site-editor의 Write/Edit로 만들거나 받을 수 없다. 리더가 2단계 전에 `public/` 아래에 받아 두거나 생성하고, 파일 목록과 출처(다운로드 URL, 생성 스크립트 경로)를 `tasks.md`에 적는다. 편집자에게는 경로·크기를 넘기며 수정·이동하지 말라고 알리고, 옛 자산 삭제(`git rm`)도 리더가 한다. 리더가 넣은 파일도 3단계 검증 대상에 넣는다. 생성 스크립트와 시안은 `Output/`(git 제외)에 둔다.
5. `_workspace/tasks.md`를 만든다.

```markdown
# 작업 보드 — {요청 한 줄 요약}
시작: {YYYY-MM-DD} · 브랜치: feature/{…} · PR: - · 작업 목록 도구: 없음(파일 보드)

| ID | 작업 | 담당(역할/ID) | 의존 | 상태 | 산출물 |
| --- | --- | --- | --- | --- | --- |
| T1 | 편집 | site-editor / - | - | todo | _workspace/01_editor_changes.md |
| T2 | 검증 | site-verifier / - | T1 | todo | _workspace/02_verifier_report.md |
| T3 | 커밋·PR 승인 | 사용자 | T2 | todo | PR URL |
| T4 | 배포 확인(미리보기 또는 머지 후 main) | deploy-ops / - | T3 | todo | _workspace/03_deploy_report_{branch}.md |
```

상태 값은 `todo / doing / done / blocked(사유)`. 보드는 리더만 고친다.

### 2단계: 편집

```
Agent(subagent_type: "site-editor", description: "Edit site for request",
      prompt: "요청 원문: {원문}\n사용자에게 확인한 추가 정보: {…}\n보고서는 마지막 메시지 본문으로 반환한다.")
```

반환된 에이전트 ID를 T1 담당 열에 적는다. 첫 줄이 `edit blocked`면 사유를 사용자에게 전하고 멈춘다. `edit done`이면 그 아래 보고서 본문을 `_workspace/01_editor_changes.md`로 저장한다(검증자·deploy-ops 보고서와 같은 방식). 세 에이전트 모두 보고서를 본문으로 돌려주고 리더가 저장한다. 런타임이 서브에이전트의 보고서 파일 쓰기를 막는 경우가 있어서, 하나의 경로로 통일해야 매번 파일이 있는지 확인할 필요가 없다. Phase 경계는 여전히 파일이라 검증자에게는 이 파일 경로를 넘긴다.

### 3단계: 검증 (재작업 루프 최대 2회)

```
Agent(subagent_type: "site-verifier", description: "Verify site change",
      prompt: "요청 원문: {원문}\n편집 보고서: _workspace/01_editor_changes.md\n작업 트리의 git diff를 검증하라.")
```

1. 반환 본문을 `_workspace/02_verifier_report.md`에 그대로 저장한다.
2. `verify PASS` → 4단계.
3. `verify NEEDS_FIX` → `SendMessage(to: {site-editor ID}, message: "_workspace/02_verifier_report.md의 Blocking을 고쳐라. Recommended는 범위가 작으면 함께. 이번에 바꾼 부분만 본문으로 보고한다.")`. 전송이 실패하면(에이전트 소멸 등) 같은 내용으로 `site-editor`를 새로 실행한다. 받은 본문을 `01_editor_changes.md` 끝에 `## 재작업 N회차`로 덧붙이고, `site-verifier`를 **새로** 실행해 `02_verifier_report_r{N}.md`로 저장한다.
4. 재작업 2회 후에도 Blocking이 남으면 멈추고, 남은 Blocking과 시도 내역을 사용자에게 보여 주고 방향을 묻는다. 같은 문제를 계속 돌리는 것보다 사람의 판단이 싸기 때문이다.
5. `verify blocked: 환경`이면 리더가 `npm ci`를 한 번 실행하고 검증을 1회 다시 한다.

### 4단계: 커밋·PR 승인 (사용자 게이트)

**기본 경로는 기능 브랜치 → PR이다. 머지는 사용자가 한다.** `main` 푸시는 곧 프로덕션 배포라서, PR 리뷰를 프로덕션 앞의 기본 관문으로 삼는다. 이전 요청에서 받은 승인은 이번 변경에 적용하지 않는다.

사용자에게 보여 줄 것: `git diff --stat`, 변경 요약 3줄 이내, 검증 판정과 Recommended/Suggested 요약.

선택지:
1. PR 열기 (기본). PR을 열면 Amplify가 `pr-<번호>` 미리보기를 자동으로 빌드하므로, 화면 변경도 따로 배포하지 않고 PR 미리보기로 확인한다.
2. 커밋만 하고 푸시하지 않음 / 중단

`dev`/`test` 푸시는 선택지에 넣지 않는다. PR 미리보기가 같은 역할을 하고, `dev`/`test`는 여러 작업이 덮어쓰는 공유 주소라서다. 사용자가 고정 주소가 필요하다며 요청할 때만 한다.

`main` 직접 푸시는 선택지에 넣지 않는다. 사용자가 **그 요청 안에서** "main에 바로 올려줘"처럼 명시했을 때만 하고, 그때도 푸시 직전에 한 번 더 확인한다.

실행 규칙:
- 커밋: 기능 브랜치에서, 바뀐 파일만 경로를 지정해 `git add`한다(`git add -A` 금지: `_workspace/` 같은 산출물이 섞이지 않게). 메시지는 변경을 한 줄로 요약하고 세션이 지정한 공동 작성자(Co-Authored-By) 줄로 끝낸다.
- PR: 전역 `pr` 스킬로 브랜치를 푸시하고 `gh pr create --fill`로 연다. 본문 끝에 세션이 지정한 PR 꼬리말을 붙인다. PR URL을 보드 머리글과 T3에 적는다.
- `dev` 미리보기(요청 시에만): `git push origin HEAD:dev`. 거부(non-fast-forward)되면 강제 푸시하지 않고 사용자에게 알리고 묻는다.
- 푸시 후 `git rev-parse HEAD`로 SHA를 얻어 T3를 `done`으로 바꾼다.

### 5단계: 배포 확인

언제: (a) 4단계에서 PR을 연 직후 — 브랜치 `pr-<PR 번호>`, 커밋은 기능 브랜치 HEAD. PR에 수정 커밋을 푸시했을 때도 같다. 요청으로 `dev`에 푸시했다면 브랜치 `dev`. (b) 사용자가 PR을 머지했다고 알리며 확인을 요청했을 때("머지했어, 배포 확인해줘"). (b)에서는 `git fetch origin` 후 `git rev-parse origin/main`을 커밋으로 쓴다(머지 커밋이라 기능 브랜치 SHA와 다르다).

```
Agent(subagent_type: "deploy-ops", description: "Check Amplify deploy",
      prompt: "브랜치: {branch}\n커밋: {SHA}\n확인할 경로와 문구: {route → 바뀐 문구}\n(진단 요청이면) 증상: {사용자 설명}")
```

1. 반환 본문을 `_workspace/03_deploy_report_{branch}.md`에 저장한다.
2. 미리보기가 `DEPLOYED`면 미리보기 URL과 PR URL을 사용자에게 준다. 프로덕션 반영은 PR 머지로 한다는 점을 알린다(리더가 `main`에 푸시하지 않는다).
3. `FAILED`이고 원인이 코드면 2단계로 돌아가 `site-editor`에게 오류 요약을 넘긴다(재작업 상한 2회는 3단계와 합산). 수정은 같은 기능 브랜치에 커밋해 PR을 갱신한다.
4. `BUILDING`, `DEPLOYED_BUT_STALE`, 「사람이 할 조치」가 있으면 그대로 사용자에게 전한다. 리더는 콘솔 작업(캐시 비우기, 재빌드)을 대신 하지 않는다.

### 6단계: 마무리

사용자에게 보고한다: 바뀐 것, 검증 결과, 배포 위치(URL)와 상태, 남은 조치. `_workspace/`는 남긴다(`.gitignore` 대상). 같은 피드백이 두 번 이상 나오거나 같은 원인으로 반복 실패하면 `harness-evolve` 스킬로 회고를 제안한다.

## 오류 처리

| 상황 | 처리 |
| --- | --- |
| 서브에이전트 실패·무응답 | 1회 재실행. 다시 실패하면 단계와 함께 사용자에게 보고 |
| hook 차단(편집 범위 밖 파일 필요) | 편집자 보고서의 「범위 밖 필요 변경」을 사용자에게 보여 주고 승인받은 뒤 리더가 직접 수정한다. 그다음 검증은 동일하게 거친다 |
| AWS 인증 만료·AWS 도구 없음 | 재시도하지 않는다. deploy-ops는 `amplify-deploy-check`의 「AWS를 쓸 수 없을 때」로 판정을 이어 간다. 사용자에게 `! aws login` 실행을 안내한다 |
| 권한 거부·사용량 한도 | 재시도하지 않는다. 어디까지 됐는지 `tasks.md`에 적고 보고 |
| 푸시 거부 | 강제 푸시 금지. 원인(non-fast-forward 등)과 선택지를 사용자에게 |

## 테스트 시나리오

### 정상 흐름
요청 "projects에 'TideLog'(설명: 조수 기록 앱, 기술: SwiftUI·WeatherKit, GitHub: https://github.com/benbytecode/tidelog, 아직 출시 전) 추가해줘"
→ 0단계 A → 1단계 `feature/add-tidelog` 생성 → T1 editor가 `projects.json`에 `liveUrl: "#"`로 추가 → T2 verifier가 `npm run build` 3 pages, `dist/projects/index.html`에 "TideLog"·"In Development" 확인, `verify PASS` → T3 사용자가 "PR 열기" 선택 → 기능 브랜치에 커밋, `pr` 스킬로 PR #N 생성 → T4 deploy-ops가 `pr-N` job `SUCCEED`, `https://pr-N.d3398yk51xv8lb.amplifyapp.com/projects/` 200 + 문구 확인 → `DEPLOYED` → 미리보기·PR URL 전달. 사용자가 머지 후 "배포 확인해줘" → `origin/main` SHA로 deploy-ops 재실행 → `03_deploy_report_main.md`.

### 오류 흐름 1: 동적 클래스 누락
요청 "team.json에 새 팀원 추가, color는 code-purple" → editor가 JSON만 추가 → verifier가 `dist/_astro/*.css`에 `border-code-purple\/50`이 없음을 발견, `NEEDS_FIX: Blocking 1건` → 리더가 editor ID로 SendMessage → editor가 매핑 객체 또는 `@source inline()` 추가 → 새 verifier가 PASS.

### 오류 흐름 2: 빌드 실패 배포
PR 머지 후 deploy-ops가 main job `FAILED`, `npm ci` 단계 실패(lock 불일치)를 보고 → 리더가 사용자에게 보고. `package-lock.json`은 편집자 범위 밖이므로 사용자 승인 후 리더가 `npm install`로 lock 갱신 → 새 기능 브랜치에서 검증 → PR로 수정본을 올린다.

### 오류 흐름 3: main 직접 배포 요청
사용자가 "이거 main에 바로 올려줘"라고 명시 → 기능 브랜치에서 검증까지 마친 뒤, 푸시 직전에 "main에 직접 푸시하면 바로 프로덕션에 배포돼요. 진행할까요?"로 한 번 더 확인 → 승인 시에만 `git switch main && git merge --ff-only feature/… && git push origin main`. fast-forward가 안 되면 멈추고 PR을 제안한다.

### 작업 목록 도구·name 없는 흐름
`TaskCreate`, `Agent.name`이 없어도 `tasks.md`의 담당 열에 기록한 ID로 `SendMessage`하여 재작업이 진행되는지 확인한다.
