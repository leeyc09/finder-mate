<img src="docs/icon.png" width="96" alt="">

# Finder Mate

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · **简体中文** · [Español](README.es.md)

Finder Mate 为 macOS 的 Finder 加上**标签页栏、双栏模式、彩色标签、Visor、剪切粘贴和拷贝路径**。

> [!WARNING]
> **安装之前**
>
> - **基本模式**无需关闭 Mac 的安全功能。
> - **完整模式**必须**关闭 SIP 和库验证**，这会降低整台 Mac 的安全性。
> - 需要 Apple 芯片。未经 Apple 公证，只在一台 Mac 上测试过。
>
> [了解详情](#️-安装前请务必阅读)

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

**[介绍网站](https://leeyc09.github.io/finder-mate/?lang=zh-Hans)**

![标签页、彩色标签、双栏模式、移动文件和 Visor](docs/demo.gif)

[观看视频](https://leeyc09.github.io/finder-mate/demo.mp4)

## 两种模式

|  | 基本模式 | 完整模式 |
|---|---|---|
| Mac 的安全功能 | **保持开启** | 关闭 SIP 和库验证 |
| Finder 版本 | 不限（macOS 14 或更高版本） | 仅 `1865.1.20` |
| 用 `⌘X` `⌘V` 移动文件、拷贝路径、右键菜单 | ✓ | ✓ |
| 双栏模式 | ✓ 两个窗口并排 | ✓ 在一个窗口内 |
| Visor | ✓ 简单版：没有滑动效果，每次打开新窗口 | ✓ |
| 标签页栏、彩色标签、程序坞进度条 | – | ✓ |

**会安装哪种模式？**

- 如果 Mac 已满足条件，会安装完整模式，否则安装基本模式。
- 如要自行选择基本模式，请运行 `./install.sh --basic`。

**使用基本模式时**

- 右键菜单需要先手动打开一次：在 Finder Mate 设置中点按**打开…**。
- 尚未在开启 SIP 的 Mac 上测试，[欢迎告诉我们结果](https://github.com/leeyc09/finder-mate/issues/new/choose)。

## 为什么要做它

[TotalFinder](https://totalfinder.binaryage.com/) 多年来让 Finder 变得更好用。但开发商 BinaryAge [已于 2021 年 1 月宣布停止开发](https://blog.binaryage.com/totalfinder-totalspaces-future/)，官网的支持列表也停在 macOS 13。

我把 Mac 升级到 macOS 27.2 后，TotalFinder 1.15.1 已无法正常使用，例如窗口的关闭按钮点了没有反应。于是我为 macOS 27.2 从头重写了自己常用的功能。

本项目不包含 TotalFinder 的代码、图片或授权功能。这是个人项目，与 BinaryAge 和 Apple 无关。

## ⚠️ 安装前请务必阅读

**完整模式必须关闭 Mac 的安全功能。**

它需要把代码放进 Finder，因此要关闭系统完整性保护（SIP）和库验证。<br>
这会**降低整台 Mac 的安全性**，而不只是 Finder。如果不清楚这意味着什么，请使用基本模式。

**两种模式都请注意**

- 不建议在工作用 Mac 或存有重要数据的 Mac 上使用。
- 这是个人制作的早期版本（0.5），只在一台 Mac 上测试过。
- 不提供任何担保，请先备份。

## 系统要求

| 项目 | 要求 |
|---|---|
| Mac | Apple 芯片（不支持 Intel） |
| macOS | 14 或更高版本。**仅在 27.2 上测试过** |
| Finder | 基本模式：版本不限。完整模式：仅 `1865.1.20` |
| 开发工具 | 仅自行构建时需要：Xcode 和 `Apple Development` 证书 |

查看 Finder 版本：

```bash
defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion
```

**只有自行构建时**才需要证书。使用下载版不需要 Xcode，也不需要证书。

1. 在 Xcode 的 **Settings → Accounts** 中添加 Apple 账户。
2. 选择 **Manage Certificates… → + → Apple Development**。

## 功能

### 两种模式均可用

| 功能 | 用法 |
|---|---|
| 双栏模式 | `⌘U`。并排显示两个文件夹 |
| 剪切粘贴 | `⌘X`，然后 `⌘V`，或使用右键菜单 |
| 拷贝路径 | 右键 → 拷贝路径。路径、URL、HFS、Windows 或名称 |
| Visor | <kbd>⌃⌥V</kbd>。在任何 App 中，Finder 都会从屏幕底部滑出 |
| 更新提醒 | 每天检查一次，有新版本时提醒。安装需自行完成 |

### 仅完整模式

| 功能 | 用法 |
|---|---|
| 标签页栏 | 始终显示在窗口上方。拖移可排序，拖出来就是新窗口 |
| 新建标签页 | `⌘T` 或 `+`。打开正在查看的文件夹 |
| 重新打开关闭的标签页 | `⇧⌘T` |
| 恢复标签页 | Finder 重新启动后，之前的窗口和标签页会回来 |
| 紧凑的标签页栏 | 设置 → 标签页（默认关闭） |
| 用数字切换标签页 | `⌘1` 至 `⌘9`（默认关闭） |
| 彩色标签 | 用标签颜色填充文件名 |
| 彩色边栏 | 用真正的文件夹图标代替边栏符号 |
| 程序坞进度条 | 在程序坞的 Finder 图标上显示拷贝进度 |

### 双栏模式
![双栏模式](docs/dual.png)

### 图标显示中的彩色标签
![图标显示中的彩色标签](docs/icons.png)

### 右键菜单
<img src="docs/menu.png" width="280" alt="右键菜单">

### 设置
<img src="docs/settings-zh-Hans.png" width="520" alt="设置">

在菜单栏的 Finder Mate 图标中选择<b>设置…</b>，或再次打开 App。其他截图来自韩文界面的 Mac。

### 语言

支持简体中文、English、한국어、日本語和 Español。默认跟随 macOS 的语言，也可以在**通用 → 语言**中单独选择。其他语言会显示英文。

译文位于 `lang/*.lproj/Localizable.strings`。如果有不通顺的地方，欢迎提交 issue。

## 安装

### 1. 更改安全设置 (仅完整模式)

我用来测试的 Mac 使用了以下三项设置。是否只需其中一部分，尚未确认。

1. 将 Mac 关机，按住电源按钮，选择**选项 → 继续**进入恢复模式。
2. 打开**实用工具 → 终端**，运行以下命令并重新启动。
   ```bash
   csrutil disable
   ```
3. 重新启动后，在终端中运行以下命令，然后再次重新启动。
   ```bash
   sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true
   sudo nvram boot-args=-arm64e_preview_abi
   ```
   如果已经在使用 `boot-args`，请先用 `nvram boot-args` 查看。上面的命令会覆盖原有的值。

### 2. 安装 App

#### 方法 1：下载（无需 Xcode）

1. 从[最新版本](https://github.com/leeyc09/finder-mate/releases/latest)下载 `FinderMate-<版本>.zip` 并解压。
2. 在终端中输入 `bash` 和一个空格。
3. 把文件夹中的 `install.sh` 拖到终端窗口中，然后按 Return。

随附的 **Read Me First.html** 以五种语言说明了详细步骤。

如需先检查下载的文件，请将此命令的结果与版本说明中的 SHA-256 比较：

```bash
shasum -a 256 ~/Downloads/FinderMate-*.zip
```

下载版未经 Apple 公证，因此会被 macOS 阻止。安装脚本会说明这一点，并在解除阻止前先询问。

#### 方法 2：从源代码构建

```bash
git clone https://github.com/leeyc09/finder-mate.git
cd finder-mate
./install.sh
```

`install.sh` 会依次执行：

1. 检查这台 Mac，并指出缺少的条件。
2. 构建并测试 App。
3. 安装 App。如果需要向 `/Library/ScriptingAdditions` 安装内容，macOS 会要求输入密码。

它不会更改安全设置。只想检查时，请运行 `./install.sh --check`。

安装后要查看各部分是否正常工作，请运行 `./install.sh --status`。它会检查文件、应用、右键菜单（完整模式下为 Finder 内的部分）和辅助功能权限。

<details>
<summary>手动安装</summary>

```bash
./build.sh                  # App
./inside/build.sh           # 载入 Finder 的部分
./inside/build.sh payload   # 测试通过后安装到个人文件夹

sudo mkdir -p /Library/ScriptingAdditions
sudo ditto inside/build/FinderMate.osax /Library/ScriptingAdditions/FinderMate.osax
sudo chown -R root:wheel /Library/ScriptingAdditions/FinderMate.osax

mkdir -p ~/Applications
ditto "build/Finder Mate.app" ~/Applications/"Finder Mate.app"
open ~/Applications/"Finder Mate.app"
```

</details>

测试过程中，会短暂出现几个模拟的 Finder 窗口。这是安全测试，请等它结束。

如果正在使用 TotalFinder，请先退出，并将它从登录项中移除。TotalFinder 运行时，Finder Mate 会等待，不会载入 Finder。

### 3. 允许权限

| 权限 | 用途 | 开启位置 |
|---|---|---|
| **辅助功能** | 接收 `⌘X` 和 `⌘V` 以移动文件 | 系统设置 → 隐私与安全性 → 辅助功能 |
| **自动化（Finder）** | 读取所选文件的路径，并为 Finder 添加功能 | 在首次出现的提示中允许 |
| **通知**（可选） | 有新版本时提醒 | 首次发现新版本时，在出现的提示中允许 |
| **登录项**（可选） | Mac 启动时自动打开 | Finder Mate 设置 → 通用 |

如果 macOS 询问是否允许“脚本添加”命令，请选择允许。为 Finder 添加功能需要它。

当**通用**标签页中的状态显示**正在运行**（基本模式下为**基本模式**）时，安装就完成了。

### 联网与隐私

- **只在检查更新时联网。** 每天一次以及每次启动时，它会向 GitHub 查询最新版本号。
- **不会发送文件或设置信息。** 但与任何连接一样，GitHub 能看到你的 IP 地址。
- **关闭方法：** **通用 → 每天检查一次更新**
- **已打开文件夹的路径只保存在这台 Mac 上。** 它用于恢复标签页，在**设置 → 标签页**中关闭恢复功能后会被删除。<br>保存位置：`~/Library/Application Support/Finder Mate/tabs.json`

## 疑难解答

| 问题 | 检查事项 |
|---|---|
| 状态：**不支持的 Finder 版本** | 完整模式不支持此 Finder 版本。macOS 更新后可能会出现。运行 `./install.sh --basic` 即可使用基本模式 |
| 没有标签页栏或颜色 | 仅在完整模式下可用。请参阅[两种模式](#两种模式) |
| 基本模式下没有右键菜单 | 在设置中点按**打开…** |
| 状态：**签名不一致，无法载入** | 用同一证书重新运行 `inside/build.sh` 和 `inside/build.sh payload`，然后重新安装 |
| 状态：**需要 Finder 的自动化权限** | 检查自动化权限 |
| `⌘X`、`⌘V` 不起作用 | 检查辅助功能权限 |
| 移除辅助功能权限后键盘和鼠标失灵（0.3 及更早版本） | 重新启动 Mac，并更新到 0.3.1 或更高版本。使用旧版本时，请先退出 Finder Mate，再关闭或移除该权限 |
| Finder 表现异常 | 在设置中关闭**在 Finder 内运行**，Finder 会立即恢复原样 |

如果 Finder 在一分钟内退出两次，Finder Mate 会自动停止。

## 更新

如果使用下载版，请下载新版本并以同样方式运行 `install.sh`。如果是从源代码构建的，请在 `finder-mate` 文件夹中运行：

```bash
git pull && ./install.sh
```

它会构建并安装新版本，Finder 也会立即切换。如果需要重新启动 Finder，脚本会提示。

## 移除

1. 在设置中关闭**在 Finder 内运行**（完整模式）和**登录时打开**，然后退出 App。
2. 删除文件。
   ```bash
   sudo rm -rf /Library/ScriptingAdditions/FinderMate.osax
   rm -rf ~/Applications/"Finder Mate.app" ~/Library/"Application Support"/"Finder Mate"
   defaults delete local.findermate
   ```
3. 如果为完整模式更改过安全设置，请恢复。**除非其他 App 需要保持关闭，否则请务必恢复。**
   ```bash
   sudo defaults delete /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation
   sudo nvram -d boot-args
   ```
   然后在恢复模式的终端中运行 `csrutil enable`，并重新启动。

## 尚不支持

- 画廊显示中的彩色标签
- 部分边栏图标的颜色，例如 iCloud、AirDrop、网络和废纸篓
- 自由调整 Visor 的大小和位置，以及更改 Visor 以外的快捷键
- 双显示器，以及在全屏 App 上方使用 Visor，均未测试

工作原理和开发记录见 [SPEC.md](SPEC.md)（韩文）。

## 反馈

安装成功了吗？无论成功与否，都欢迎告诉我们。

- [提交安装结果](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)
- [报告错误](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- [修正翻译](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)
- 代码贡献：[CONTRIBUTING.md](CONTRIBUTING.md)
- 安全问题：[SECURITY.md](SECURITY.md)

## 支持

如果它对你有帮助，欢迎请我喝杯咖啡。☕️

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

## 许可证

[GPL-3.0](LICENSE)。可以自由使用和修改。分发修改后的版本时，必须以相同许可证公开源代码。

---

TotalFinder 是 BinaryAge 的名称，Finder 和 macOS 是 Apple Inc. 的名称或商标。
