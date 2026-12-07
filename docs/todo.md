# 할 일

사이트 코드 밖에서 해야 하거나, 나중으로 미룬 일을 모아 두는 곳이에요. 사이트 기능 개선 후보는 [site-improvements.md](site-improvements.md)에, 배포 구성은 [deployment.md](deployment.md)에 있어요. 끝낸 항목은 지우지 말고 상태를 "완료"로 바꾸고 날짜를 적어요.

처음 정리한 날: 2026-12-07

## 이메일

현재 구성: `benbytecode.com`의 메일은 Cloudflare Email Routing이 받아요(MX `route1/2/3.mx.cloudflare.net`, SPF, DKIM `cf2024-1`). `support@benbytecode.com` → 회사 Gmail로 전달, 2026-12-07 수신 테스트 완료. Catch-all은 꺼져 있어요.

| # | 할 일 | 메모 | 상태 |
|---|---|---|---|
| E1 | **개인 주소 `benjamin.kim@benbytecode.com` 만들기** | Cloudflare Email Routing에 규칙을 하나 더 추가하면 돼요(Destination addresses에서 받을 개인 주소 인증 → Routing rules에 `benjamin.kim` → Send to an email). DNS 변경은 필요 없어요. **받기만 돼요.** 이 주소로 보내기까지 필요해지면 E3를 검토해요. | 대기 |
| E2 | **`support@`로 답장 보내기 (선택)** | Gmail 설정 → 계정 → "다른 주소에서 메일 보내기"로 연결. SPF에 Google 발신 서버도 넣어야 받는 쪽에서 스팸으로 덜 분류돼요. | 대기 |
| E3 | **도메인 메일을 iCloud+로 옮길지 결정** | iCloud+ 사용자 지정 이메일 도메인을 쓰면 `support@`와 개인 주소 모두 iPhone·Mac 메일 앱에서 주고받을 수 있어요. 대신 MX는 한 곳만 가리킬 수 있어서 Cloudflare Email Routing을 끄고 MX·SPF·DKIM·`apple-domain` TXT를 Apple 값으로 바꿔야 하고, `support@` 메일도 Gmail이 아니라 iCloud로 들어오게 돼요. 바꾸는 사이에 잠깐 메일을 못 받을 수 있어요. 2026-12-07에는 "support는 지금처럼 Gmail로" 두기로 해서 보류. | 보류 |

## 앱 지원 페이지 이전 후속 (PR #11)

| # | 할 일 | 메모 | 상태 |
|---|---|---|---|
| A1 | **App Store Connect URL 바꾸기** | 세 앱의 Support URL과 Privacy Policy URL을 `https://www.benbytecode.com/apps/<앱>/`, `/apps/<앱>/privacy/`로. DailyReps 한국어 현지화는 `/apps/dailyreps/ko/`, `/apps/dailyreps/ko/privacy/`. 개인정보 처리방침 URL은 앱 정보에서 바로, Support URL은 버전 정보라 다음 버전 제출 때 바뀌어요. | 대기 |
| A2 | **기존 GitHub Pages 지원 사이트 3개 정리** | `benbytecode.github.io/<App>-Support/`. A1을 끝낸 뒤, 옛 주소를 새 주소로 보내는 리다이렉트 페이지로 바꾸거나 닫아요. 설치된 앱이나 심사 중인 버전이 옛 주소를 쓸 수 있어서 A1보다 먼저 지우지 않아요. | 대기 |

## 리포·사이트

| # | 할 일 | 메모 | 상태 |
|---|---|---|---|
| R1 | **리포 공개 범위 결정** | 리포가 공개(public)라, PR #12에서 사이트에서 뺀 팀원 휴대폰 번호·개인 이메일이 git 기록에는 남아 있어요. 기록을 지우려면 `main` 기록을 다시 쓰고 강제 푸시해야 해서 권하지 않아요. 걱정되면 리포를 비공개로 바꾸는 게 현실적이에요(Amplify GitHub 연결이 계속 접근할 수 있는지 확인). | 대기 |
| R2 | **헤더 메뉴 링크에 끝 슬래시** | `Header.astro`의 `/projects`, `/about`이 끝 슬래시 없이 되어 있어서 누를 때마다 Amplify 리다이렉트를 한 번 더 거쳐요. `/projects/`, `/about/`로. 홈 히어로 버튼 두 개도 함께 고쳤어요. | 완료 (2026-12-07, PR #14) |
| R3 | **About 낡은 주석 정리** | `about.astro`에 "Removed the outermost div, Header, and Footer components" 주석이 남아 있어요. index·projects의 같은 종류 메모도 함께 지웠어요. | 완료 (2026-12-07, PR #14) |
