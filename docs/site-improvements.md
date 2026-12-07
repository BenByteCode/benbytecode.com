# 사이트 개선 노트

benbytecode.com을 개선할 후보를 모아 두는 곳이에요. 처음 작성한 날은 2026-12-06이고, 출시 앱 3개(FlipHanzi, DailyReps, BirdieBoard)로 프로젝트 목록을 바꾼 PR #4 직후에 정리했어요. 항목을 진행하면 상태와 PR 번호를 적어요.

## 사이트

| # | 항목 | 이유 | 상태 |
|---|---|---|---|
| 1 | **홈 화면을 출시한 앱 중심으로** | 홈 문구는 "web, iOS, visionOS"와 풀스택 웹을 내세우지만, 실제로 출시한 결과물은 iOS·watchOS 앱 3개예요. 홈에 앱 섹션을 두면 무엇을 만드는 팀인지 바로 보여요. | 진행 중 (`feature/apps-showcase`) |
| 2 | **프로젝트 카드에 앱 아이콘과 App Store 배지** | "View Live" 문구 대신 Apple 공식 배지를 쓰면 앱이라는 점과 누를 곳이 분명해져요. | 진행 중 (`feature/apps-showcase`) |
| 3 | **앱별 개인정보 처리방침·지원 페이지를 이 사이트로 모으기** | App Store에는 지원 URL과 개인정보 처리방침 URL이 필요해요. 지금 DailyReps는 별도의 `DailyReps-Support` 사이트를 써요. `benbytecode.com/apps/<앱>/privacy` 같은 주소로 모으면 관리할 곳이 줄고 회사 사이트로서 신뢰도가 올라가요. 옮기면 App Store Connect의 URL도 바꿔야 해요. | 대기 |
| 4 | **링크 미리보기와 검색 노출** | Open Graph·Twitter 메타 태그와 사이트맵이 없어요. 메신저나 SNS에 링크를 붙이면 이미지 없는 미리보기가 떠요. | 대기 |
| 5 | **About 페이지의 개인 연락처 줄이기** | 두 사람의 개인 휴대폰 번호와 개인 이메일이 공개돼 있어요. 번호는 빼고 회사 이메일 하나로 줄이는 걸 권해요. 사실 정보라 바꿀 값은 사용자가 정해요. | 대기 |
| 6 | **favicon 정리** | `Layout.astro`의 favicon `type`이 `image/jpeg`인데 실제 파일은 PNG예요. `public/favicon.svg`는 쓰이지 않아요. | 대기 |

이미 끝낸 것:
- 비공개 리포로 연결된 GitHub 버튼 숨김, BirdieBoard App Store 링크 404 수정 (PR #4)

## 하네스

| 항목 | 내용 | 상태 |
|---|---|---|
| deploy-ops 대기 방식 | hook이 `sleep`을 막아서, 빌드 재조회 상한 10회를 1분 30초쯤에 다 써요. 빌드는 보통 1~2분이 걸려서 PR #4 머지 확인 때 빌드가 끝나기 4초 전에 멈췄어요. hook에서 짧은 `sleep`(30초 이하)을 허용하거나, 상한을 횟수 대신 시간(예: 5분)으로 정해요. | 대기 |
| deploy-ops 명령 체인 | 파이프·`;`·`for` 루프를 쓰다가 hook에 막히는 일이 반복됐어요. 위임할 때 "명령은 하나씩" 지시를 넣으니 줄었어요. 에이전트 지침에도 넣어요. | 대기 |
| 이미지 같은 바이너리 자산 | site-editor는 Write/Edit만 써서 이미지 파일을 받거나 만들 수 없어요. 이번에는 리더가 `public/images/apps/`에 아이콘과 배지를 받아 넣었어요. 오케스트레이터에 이 경로를 적어 둬요. | 대기 |
