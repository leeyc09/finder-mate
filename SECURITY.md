# Security

[한국어](#보안)

## Reporting a problem

Please **do not open a public issue**. Use [Report a vulnerability](https://github.com/leeyc09/finder-mate/security/advisories/new) instead. Only the maintainer can read it. Any language is fine.

Useful to include: the version, what an attacker could do, and the steps to show it. This is a personal project, so there is no fixed response time and no reward. Please give me a chance to fix it before you publish it.

Only the [latest release](https://github.com/leeyc09/finder-mate/releases/latest) gets fixes.

## What you should know

- Basic mode leaves the security features of the Mac on and puts nothing into Finder. Full mode works only with System Integrity Protection and library validation turned off. This lowers the security of the whole Mac. It is a known condition, not something a report can fix.
- The download is signed with the project's own certificate and is **not notarized by Apple**. The part inside Finder loads only code signed with that certificate. If you build it yourself, it accepts only your own developer team.
- The app connects to the internet for one thing: once a day it asks GitHub for the latest version number. You can turn this off in the settings. It installs nothing by itself.
- Accessibility is used to receive `⌘X`, `⌘V` and `⌘U`, only while Finder is in front. Keys are not stored or sent.

Of special interest: getting other code loaded into Finder through the loader, tricking the installer, and anything that loses files or blocks the keyboard.

---

## 보안

보안 문제는 **공개 이슈로 올리지 마시고** [Report a vulnerability](https://github.com/leeyc09/finder-mate/security/advisories/new)로 알려 주세요. 관리자만 읽을 수 있습니다. 버전, 어떤 일이 가능한지, 재현 방법을 적어 주시면 됩니다. 개인 프로젝트라 답변 기한이나 보상은 없습니다. 공개하기 전에 고칠 시간을 주시면 고맙겠습니다. 수정은 최신 버전에만 합니다.

- 기본 모드는 Mac의 보안 기능을 켜 둔 채로 작동하고 Finder 안에 아무것도 넣지 않습니다. 전체 모드는 SIP와 라이브러리 검증을 꺼야 작동하며, 이 때문에 Mac 전체의 보안이 낮아집니다. 이미 알려진 조건입니다.
- 내려받는 파일은 이 프로젝트의 자체 인증서로 서명했고 **Apple의 공증은 받지 않았습니다.** Finder 안의 로더는 그 인증서로 서명된 코드만 불러옵니다.
- 인터넷에는 하루에 한 번 GitHub에서 최신 버전 번호를 확인할 때만 연결합니다. 설정에서 끌 수 있습니다.
- 손쉬운 사용 권한은 Finder가 앞에 있을 때 `⌘X`, `⌘V`, `⌘U`를 받는 데만 씁니다. 키 입력을 저장하거나 보내지 않습니다.
