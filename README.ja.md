<img src="docs/icon.png" width="96" alt="">

# Finder Mate

[English](README.md) · [한국어](README.ko.md) · **日本語** · [简体中文](README.zh-Hans.md) · [Español](README.es.md)

macOSのFinderに**タブバー、デュアルモード、カラーラベル、Visor、カット＆ペースト、パスのコピー**を加えるアプリです。

> [!WARNING]
> **インストールの前に**
>
> - **基本モード**は、Macの保護機能をオンにしたまま使えます。
> - **フルモード**は、**SIPとライブラリ検証をオフにする必要があります**。Mac全体の安全性が下がります。
> - Appleシリコンが必要です。Appleの公証は受けておらず、確認したMacは1台だけです。
>
> [詳しく読む](#️-インストール前に必ずお読みください)

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

**[紹介サイト](https://leeyc09.github.io/finder-mate/?lang=ja)**

![タブ、カラーラベル、デュアルモード、ファイルの移動、Visor](docs/demo.gif)

[動画で見る](https://leeyc09.github.io/finder-mate/demo.mp4)

## 2つのモード

|  | 基本モード | フルモード |
|---|---|---|
| Macの保護機能 | **オンのまま** | SIPとライブラリ検証をオフ |
| Finderのバージョン | 問わない（macOS 14以降） | `1865.1.20`のみ |
| `⌘X` `⌘V`でファイル移動、パスのコピー、右クリックメニュー | ✓ | ✓ |
| デュアルモード | ✓ 2つのウインドウを並べる | ✓ 1つのウインドウの中 |
| Visor | ✓ シンプル版：スライドなし、毎回新しいウインドウ | ✓ |
| タブバー、カラーラベル、Dockのバー | – | ✓ |

**どちらのモードになりますか？**

- 条件がすでにそろっているMacにはフルモード、それ以外のMacには基本モードが入ります。
- 自分で基本モードを選ぶには、`./install.sh --basic`を実行します。

**基本モードを使う場合**

- 右クリックメニューは、最初に一度オンにする必要があります。Finder Mateの設定で<b>オンにする…</b>を押してください。
- SIPがオンのMacではまだ確認できていません。[結果をお知らせください](https://github.com/leeyc09/finder-mate/issues/new/choose)。

## 作った理由

[TotalFinder](https://totalfinder.binaryage.com/)は、長年Finderを便利にしてくれたアプリです。しかし、開発元のBinaryAgeは[2021年1月に開発終了を発表し](https://blog.binaryage.com/totalfinder-totalspaces-future/)、公式サイトの対応一覧もmacOS 13で止まっています。

MacをmacOS 27.2に上げたところ、TotalFinder 1.15.1はウインドウの閉じるボタンが反応しないなど、まともに使えなくなりました。そこで、よく使っていた機能をmacOS 27.2向けに一から書き直しました。

TotalFinderのコード、画像、ライセンス機能は含まれていません。個人のプロジェクトで、BinaryAgeおよびAppleとは関係ありません。

## ⚠️ インストール前に必ずお読みください

**フルモードでは、Macの保護機能をオフにする必要があります。**

Finderの中にコードを入れる方式のため、システム整合性保護（SIP）とライブラリ検証をオフにします。<br>
Finderだけでなく、**Mac全体の安全性が下がります。** 意味がよくわからない場合は、基本モードを使ってください。

**どちらのモードでも**

- 仕事用のMacや大切なデータのあるMacでは使わないでください。
- 個人が作った初期バージョン（0.5）で、確認したMacは1台だけです。
- 無保証ですので、先にバックアップを取ってください。

## 必要な環境

| 項目 | 条件 |
|---|---|
| Mac | Appleシリコン（Intelは非対応） |
| macOS | 14以降。**27.2でのみ確認** |
| Finder | 基本モード：バージョンを問わない。フルモード：`1865.1.20`のみ |
| 開発ツール | 自分でビルドする場合のみ：Xcodeと`Apple Development`証明書 |

Finderのバージョンは次のコマンドで確認できます。

```bash
defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion
```

証明書が必要なのは、**自分でビルドする場合だけ**です。ダウンロード版にはXcodeも証明書も必要ありません。

1. Xcodeの**Settings → Accounts**でAppleアカウントを追加します。
2. **Manage Certificates… → + → Apple Development**を選びます。

## 機能

### 両方のモード

| 機能 | 使い方 |
|---|---|
| デュアルモード | `⌘U`。2つのフォルダを並べて表示 |
| カット＆ペースト | `⌘X`のあと`⌘V`、または右クリックメニュー |
| パスをコピー | 右クリック → パスをコピー。パス、URL、HFS、Windows、名前 |
| Visor | <kbd>⌃⌥V</kbd>。どのアプリからでも、画面の下からFinderが現れます |
| アップデートのお知らせ | 1日1回確認し、新しいバージョンがあれば知らせます。インストールはご自身で |

### フルモードのみ

| 機能 | 使い方 |
|---|---|
| タブバー | ウインドウの上に常に表示。ドラッグで並べ替え、外に出すと新しいウインドウに |
| 新規タブ | `⌘T`または`+`。見ているフォルダが開きます |
| 閉じたタブを再度開く | `⇧⌘T` |
| タブの復元 | Finderを再起動すると、開いていたウインドウとタブが戻ります |
| 細いタブバー | 設定 → タブ（初期設定はオフ） |
| 番号でタブを切り替え | `⌘1`〜`⌘9`（初期設定はオフ） |
| カラーラベル | ファイル名をタグの色で塗ります |
| カラーサイドバー | サイドバーの記号を本物のフォルダアイコンに変えます |
| Dockの進行状況バー | コピーの進み具合をDockのFinderアイコンに表示 |

### デュアルモード
![デュアルモード](docs/dual.png)

### アイコン表示のカラーラベル
![アイコン表示のカラーラベル](docs/icons.png)

### 右クリックメニュー
<img src="docs/menu.png" width="280" alt="右クリックメニュー">

### 設定
<img src="docs/settings-ja.png" width="520" alt="設定">

メニューバーのFinder Mateアイコンから<b>設定…</b>を選ぶか、アプリをもう一度開くと表示されます。ほかの画像は韓国語のMacで撮影したものです。

### 言語

日本語、English、한국어、简体中文、Españolに対応しています。macOSの言語に従い、**一般 → 言語**で個別に選ぶこともできます。それ以外の言語では英語で表示されます。

翻訳は`lang/*.lproj/Localizable.strings`にあります。不自然な表現があれば、Issueでお知らせください。

## インストール

### 1. セキュリティ設定を変える (フルモードのみ)

確認に使ったMacの設定は次の3つです。一部だけで足りるかどうかは確認していません。

1. Macの電源を切り、電源ボタンを長押しして**オプション → 続ける**を選び、復旧モードに入ります。
2. **ユーティリティ → ターミナル**を開いて実行し、再起動します。
   ```bash
   csrutil disable
   ```
3. 再起動後、ターミナルで実行し、もう一度再起動します。
   ```bash
   sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true
   sudo nvram boot-args=-arm64e_preview_abi
   ```
   すでに`boot-args`を使っている場合は、先に`nvram boot-args`で確認してください。上のコマンドは既存の値を上書きします。

### 2. インストールする

#### 方法1. ダウンロード（Xcode不要）

1. [最新リリース](https://github.com/leeyc09/finder-mate/releases/latest)から`FinderMate-<バージョン>.zip`を入手して展開します。
2. ターミナルに`bash`と半角スペースを入力します。
3. フォルダ内の`install.sh`をターミナルのウインドウにドラッグし、Returnを押します。

詳しい手順は、同梱の**Read Me First.html**に5言語で書かれています。

ダウンロードしたファイルを先に確認するには、このコマンドの結果をリリースノートのSHA-256と比べてください。

```bash
shasum -a 256 ~/Downloads/FinderMate-*.zip
```

Appleの公証を受けていないため、macOSがブロックします。スクリプトがそのことを説明し、解除する前に確認します。

#### 方法2. ソースからビルド

```bash
git clone https://github.com/leeyc09/finder-mate.git
cd finder-mate
./install.sh
```

`install.sh`は次のことを行います。

1. このMacを確認し、足りないものを知らせます。
2. アプリをビルドし、テストします。
3. インストールします。`/Library/ScriptingAdditions`に入れるものがある場合は、macOSがパスワードを求めます。

セキュリティ設定は変更しません。確認だけなら`./install.sh --check`を実行してください。

インストール後に各部分が動いているかを確かめるには、`./install.sh --status`を実行します。ファイル、アプリ、右クリックメニュー（フルモードではFinder内の部分）、アクセシビリティの許可を確認します。

<details>
<summary>手動でインストール</summary>

```bash
./build.sh                  # アプリ
./inside/build.sh           # Finderに入る部分
./inside/build.sh payload   # テストに通ればホームフォルダにインストール

sudo mkdir -p /Library/ScriptingAdditions
sudo ditto inside/build/FinderMate.osax /Library/ScriptingAdditions/FinderMate.osax
sudo chown -R root:wheel /Library/ScriptingAdditions/FinderMate.osax

mkdir -p ~/Applications
ditto "build/Finder Mate.app" ~/Applications/"Finder Mate.app"
open ~/Applications/"Finder Mate.app"
```

</details>

テスト中は、偽のFinderウインドウがいくつか一時的に表示されます。安全確認のテストなので、終わるまでお待ちください。

TotalFinderを使っている場合は、先に終了し、ログイン項目からも外してください。起動している間、Finder MateはFinderに入らずに待機します。

### 3. 許可する

| 許可 | 使いみち | 設定する場所 |
|---|---|---|
| **アクセシビリティ** | `⌘X`と`⌘V`を受け取ってファイルを移動 | システム設定 → プライバシーとセキュリティ → アクセシビリティ |
| **オートメーション（Finder）** | 選択したファイルのパスを読み、Finderに機能を加える | 最初に表示される確認画面で許可 |
| **通知**（任意） | 新しいバージョンを知らせる | 新しいバージョンが最初に見つかったときの確認画面で許可 |
| **ログイン項目**（任意） | Macの起動時に自動で開く | Finder Mateの設定 → 一般 |

「スクリプティング機能追加」のコマンドを許可するか聞かれたら、許可してください。Finderに機能を加えるために必要です。

**一般**タブの状態が**動作中**（基本モードでは**基本モード**）になれば完了です。

### インターネット接続とプライバシー

- **インターネットに接続するのは、アップデートを確認するときだけです。** 1日1回と起動時に、GitHubへ最新のバージョン番号を問い合わせます。
- **ファイルや設定の情報は送りません。** ただし、通常の接続と同じくGitHubにはIPアドレスが見えます。
- **オフにする場所：** **一般 → 1日1回アップデートを確認**
- **開いているフォルダのパスは、このMacにだけ保存します。** タブの復元に使い、**設定 → タブ**で復元をオフにすると削除されます。<br>保存場所：`~/Library/Application Support/Finder Mate/tabs.json`

## 困ったときは

| 症状 | 確認すること |
|---|---|
| 状態が**未対応のFinderバージョン** | フルモードが対応していないFinderのバージョンです。macOSのアップデート後に起こることがあります。`./install.sh --basic`を実行すると基本モードで使えます |
| タブバーや色が表示されない | フルモード専用です。[2つのモード](#2つのモード)をご覧ください |
| 基本モードで右クリックメニューが出ない | 設定で<b>オンにする…</b>を押します |
| 状態が**署名が一致しないため読み込めません** | 同じ証明書で`inside/build.sh`と`inside/build.sh payload`をもう一度実行し、インストールし直します |
| 状態が**Finderのオートメーション許可が必要です** | オートメーションの許可を確認します |
| `⌘X`、`⌘V`が効かない | アクセシビリティの許可を確認します |
| アクセシビリティの許可を外したあと、キーボードとマウスが使えない（0.3以前） | Macを再起動し、0.3.1以降にアップデートします。古いバージョンでは、許可をオフにしたり削除したりする前にFinder Mateを終了してください |
| Finderの様子がおかしい | 設定で**Finderの中で動作**をオフにすると、すぐに元のFinderに戻ります |

Finderが1分以内に2回終了すると、Finder Mateは自動的に停止します。

## アップデート

ダウンロード版の場合は、新しいバージョンを入手して同じ方法で`install.sh`を実行します。ソースからビルドした場合は、`finder-mate`フォルダで実行します。

```bash
git pull && ./install.sh
```

新しいバージョンをビルドしてインストールし、Finderもすぐに切り替わります。Finderの再起動が必要な場合は、スクリプトが知らせます。

## 削除する

1. 設定で**Finderの中で動作**（フルモード）と**ログイン時に開く**をオフにし、アプリを終了します。
2. ファイルを削除します。
   ```bash
   sudo rm -rf /Library/ScriptingAdditions/FinderMate.osax
   rm -rf ~/Applications/"Finder Mate.app" ~/Library/"Application Support"/"Finder Mate"
   defaults delete local.findermate
   ```
3. フルモードのためにセキュリティ設定を変更した場合は、元に戻します。**ほかのアプリのためにオフにしている場合を除き、必ず戻してください。**
   ```bash
   sudo defaults delete /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation
   sudo nvram -d boot-args
   ```
   そのあと、復旧モードのターミナルで`csrutil enable`を実行し、再起動します。

## まだできないこと

- ギャラリー表示のカラーラベル
- iCloud、AirDrop、ネットワーク、ゴミ箱など、一部のサイドバーアイコンの色
- Visorの自由なサイズと位置、Visor以外のショートカットの変更
- 2台のディスプレイと、フルスクリーンアプリの上でのVisorは未確認

しくみと開発の記録は[SPEC.md](SPEC.md)（韓国語）にあります。

## ご意見

インストールできましたか？ できなかった場合も、お知らせいただけると助かります。

- [インストール結果を送る](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)
- [バグを報告する](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- [翻訳を直す](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)
- コード：[CONTRIBUTING.md](CONTRIBUTING.md)
- セキュリティの問題：[SECURITY.md](SECURITY.md)

## 支援

お役に立てたら、コーヒー1杯分の応援をいただけるとうれしいです。☕️

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

## ライセンス

[GPL-3.0](LICENSE)。自由に使い、変更できます。変更したものを配布する場合は、ソースも同じライセンスで公開する必要があります。

---

TotalFinderはBinaryAgeの、FinderとmacOSはApple Inc.の名称または商標です。
