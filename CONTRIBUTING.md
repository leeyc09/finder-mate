# Contributing

[한국어](#기여하기)

Thank you for helping. Any language is fine.

**The most useful thing right now is an [installation report](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)**, whether it worked or not. Finder Mate has been tested on one Mac. Do not turn off security features only to help: read the [warning](README.md#️-read-this-before-you-install) first.

- **Bugs:** use the [bug form](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml).
- **Translations:** use the [translation form](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml), or change `lang/<language>.lproj/Localizable.strings` and open a pull request. Keep the keys and every `%@`.
- **Security problems:** see [SECURITY.md](SECURITY.md).
- **New features:** open an issue before you write code, so that no work is wasted.

## Changing the code

You need Xcode and an `Apple Development` certificate. [SPEC.md](SPEC.md) (in Korean) explains how it works.

| Folder | What it is |
|---|---|
| `Sources` | The app in the menu bar (Swift) |
| `inside` | The part that runs in Finder, and its loader (Objective-C) |
| `menu` | The right-click menu of basic mode, a Finder extension (Swift) |
| `lang` | The texts of the app |
| `docs` | The website and the pictures |

Before you open a pull request, run both tests. They do not touch Finder.

```bash
./build.sh && "build/Finder Mate.app/Contents/MacOS/FinderMate" --logictest
./inside/build.sh test
```

Then try it in the real Finder with `./install.sh`, and say in the pull request what you tried and on which macOS version.

- Keep a pull request to one subject.
- **Do not use code, images, names or licensing features from TotalFinder.** Do not paste decompiled code. Describe what it should do instead.
- Finder must keep working when something fails: when in doubt, do nothing.
- Keep listening for keys only while Finder is in front. Anything else can block the whole Mac.

Contributions are published under [GPL-3.0](LICENSE).

---

## 기여하기

도와주셔서 고맙습니다. 어느 언어로 쓰셔도 됩니다.

**지금 가장 도움이 되는 것은 [설치 결과](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)입니다.** 성공이든 실패든 좋습니다. 다만 돕기 위해서 일부러 보안 기능을 끄지는 마세요. [주의 사항](README.ko.md#️-설치-전에-꼭-읽어-주세요)을 먼저 읽어 주세요.

- **버그:** [버그 양식](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- **번역:** [번역 양식](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)을 쓰거나 `lang/<언어>.lproj/Localizable.strings`를 고쳐 풀 리퀘스트를 보내 주세요. 키와 `%@`는 그대로 두세요.
- **보안 문제:** [SECURITY.md](SECURITY.md)
- **새 기능:** 코드를 쓰기 전에 이슈로 먼저 이야기해 주세요.

코드를 고쳤다면 위의 두 시험을 돌리고, 실제 Finder에서 확인한 내용과 macOS 버전을 풀 리퀘스트에 적어 주세요. **TotalFinder의 코드, 그림, 이름, 라이선스 기능은 쓰지 않습니다.** 디컴파일한 코드도 붙여 넣지 마세요. 기여하신 내용은 [GPL-3.0](LICENSE)으로 공개됩니다.
