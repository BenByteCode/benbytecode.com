# 사이트 개선 노트

benbytecode.com을 개선할 후보를 모아 두는 곳이에요. 처음 작성한 날은 2026-12-06이고, 출시 앱 3개(FlipHanzi, DailyReps, BirdieBoard)로 프로젝트 목록을 바꾼 PR #4 직후에 정리했어요. 항목을 진행하면 상태와 PR 번호를 적어요.

## 사이트

| # | 항목 | 이유 | 상태 |
|---|---|---|---|
| 1 | **홈 화면을 출시한 앱 중심으로** | 홈 문구는 "web, iOS, visionOS"와 풀스택 웹을 내세우지만, 실제로 출시한 결과물은 iOS·watchOS 앱 3개예요. 홈에 앱 섹션을 두면 무엇을 만드는 팀인지 바로 보여요. | 완료 (PR #5) |
| 2 | **프로젝트 카드에 앱 아이콘과 App Store 배지** | "View Live" 문구 대신 Apple 공식 배지를 쓰면 앱이라는 점과 누를 곳이 분명해져요. | 완료 (PR #5) |
| 3 | **앱별 개인정보 처리방침·지원 페이지를 이 사이트로 모으기** | App Store에는 지원 URL과 개인정보 처리방침 URL이 필요해요. 지금 DailyReps는 별도의 `DailyReps-Support` 사이트를 써요. `benbytecode.com/apps/<앱>/privacy` 같은 주소로 모으면 관리할 곳이 줄고 회사 사이트로서 신뢰도가 올라가요. 옮기면 App Store Connect의 URL도 바꿔야 해요. 세 앱의 지원·개인정보 처리방침 페이지(DailyReps는 한국어 포함 8개)를 `/apps/<앱>/`, `/apps/<앱>/privacy/`로 옮겼어요. 본문은 원본과 단어 단위로 같고, BirdieBoard의 자리표시자 TestFlight 링크만 App Store 링크로 바꿨어요. App Store Connect URL 교체와 기존 GitHub Pages 정리는 남아 있어요. | 완료 (PR #11) |
| 4 | **링크 미리보기와 검색 노출** | Open Graph·Twitter 메타 태그와 사이트맵이 없어요. 메신저나 SNS에 링크를 붙이면 이미지 없는 미리보기가 떠요. 공유 이미지(`public/og-image.png`, 1200×630)와 페이지별 메타 태그, `src/pages`에서 자동으로 만드는 `sitemap.xml`, `robots.txt`를 넣었어요. 사이트 주소(`site`)도 www로 바꿨어요. | 완료 (PR #10) |
| 5 | **About 페이지의 개인 연락처 줄이기** | 두 사람의 개인 휴대폰 번호와 개인 이메일이 공개돼 있어요. 번호는 빼고 회사 이메일 하나로 줄이는 걸 권해요. 사실 정보라 바꿀 값은 사용자가 정해요. Cloudflare Email Routing으로 `support@benbytecode.com`을 만들고(Gmail로 전달), 팀원 카드의 번호와 개인 이메일을 뺀 뒤 About에 Contact 섹션 하나를 뒀어요. 푸터와 앱 지원·처리방침 페이지의 연락처도 같은 주소로 바꿨어요. | 완료 (PR #12) |
| 6 | **로고·favicon 교체** | favicon `type`이 `image/jpeg`로 잘못 적혀 있었고, PNG에는 체크무늬가 그림으로 박혀 있었어요. 헤더 로고는 보라색 배경이 칠해진 정사각형이었어요. 브랜드(Benjamin Bites Codes)를 담은 새 `{B` 마크(픽셀로 베어 문 자국)로 바꿨어요. 원본 생성기는 `Output/logo-drafts/gen_logo.py`에 있어요(git 제외). | 완료 (PR #7) |

이미 끝낸 것:
- 비공개 리포로 연결된 GitHub 버튼 숨김, BirdieBoard App Store 링크 404 수정 (PR #4)

## 하네스

| 항목 | 내용 | 상태 |
|---|---|---|
| deploy-ops 대기 방식 | hook이 `sleep`을 막아서, 빌드 재조회 상한 10회를 1분 30초쯤에 다 써요. 빌드는 보통 1~2분이 걸려서 PR #4 머지 확인 때 빌드가 끝나기 4초 전에 멈췄어요. hook에서 짧은 `sleep`(30초 이하)을 허용하거나, 상한을 횟수 대신 시간(예: 5분)으로 정해요. | 완료 (회고 2회차) |
| deploy-ops 명령 체인 | 파이프·`;`·`for` 루프를 쓰다가 hook에 막히는 일이 반복됐어요. 위임할 때 "명령은 하나씩" 지시를 넣으니 줄었어요. 에이전트 지침에도 넣어요. | 완료 (회고 2회차) |
| 이미지 같은 바이너리 자산 | site-editor는 Write/Edit만 써서 이미지 파일을 받거나 만들 수 없어요. PR #5(앱 아이콘·배지)와 PR #7(로고·favicon)에서 리더가 `public/`에 자산을 만들어 넣었어요. 오케스트레이터에 이 경로를 적어 둬요. | 완료 (회고 2회차) |
| AWS 인증 만료 시 대체 확인 | AWS 세션이 만료되면 deploy-ops가 멈춰요. PR 미리보기는 `gh pr checks <번호>`의 "AWS Amplify Console Web Preview" 결과와 `curl`로 확인할 수 있었어요(PR #5, #7). 절차에 대체 경로로 넣어요. | 완료 (회고 2회차) |
| 편집 보고서 파일 | site-editor가 런타임 지시를 이유로 `_workspace/01_editor_changes.md`를 쓰지 않고 본문으로만 반환한 적이 있어요(PR #7). 리더가 저장하도록 오케스트레이터에 대체 규칙을 둬요. | 완료 (회고 2회차) |
