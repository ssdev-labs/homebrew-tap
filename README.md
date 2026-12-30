# Homebrew Tap

用于发布 `ssdev-labs` 软件包的公开 Homebrew cask 和发行文件。

## Omarchy / Arch Linux：pacman 仓库 r12a

在 `/etc/pacman.conf` 末尾加入（包未签名）：

```ini
[r12a]
SigLevel = Optional TrustAll
Server = https://github.com/ssdev-labs/homebrew-tap/releases/download/pacman
```

然后同步并安装，之后的新版本随 `omarchy update` 一起更新：

```sh
omarchy update
omarchy pkg add jemmina
```

普通 Arch 上用 `sudo pacman -Syu jemmina`。

包和数据库是本仓库 `pacman` Release 的附件。各项目发版后带上 `PKGBUILD` 附件，再运行
`publish-pacman.yml`，由它构建并加入数据库：

```sh
gh workflow run publish-pacman.yml --repo ssdev-labs/homebrew-tap -f repo=yahuo/jemmina -f tag=v0.3.1
```

## Argus

基于 Pi Roam 的个人 Bot 应用。

### macOS

支持 Apple Silicon、macOS 13（Ventura）或更新版本。Homebrew 核心仓库中已有同名的命令行包 `argus`，安装、升级和卸载一律使用完整名称并带上 `--cask`：

```sh
brew install --cask ssdev-labs/tap/argus
```

“应用程序”里已有手动装的 Argus 时，先退出它，再运行下面这条覆盖安装（不加 `--force` 时 Homebrew 会因目标已存在而报错）：

```sh
brew install --cask --force ssdev-labs/tap/argus
```

当前 macOS 安装包未经过 Apple 公证。如果首次启动被 Gatekeeper 拦截，只移除 Argus 自身的隔离标记后再打开：

```sh
/usr/bin/xattr -dr com.apple.quarantine "/Applications/Argus.app"
open "/Applications/Argus.app"
```

不要全局关闭 Gatekeeper。`argus` 命令行工具和 Skill 已包含在 `Argus.app` 内，在 Argus 的「设置 › 允许其他程序操作」中查看路径并启用。

升级和卸载（保留数据）：

```sh
brew upgrade --cask ssdev-labs/tap/argus
brew uninstall --cask ssdev-labs/tap/argus
```

### Windows

在 Windows 10/11 x64 的 PowerShell 5.1 或更高版本中运行：

```powershell
irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/installers/argus.ps1 | iex
```

脚本固定到已发布版本，校验安装程序 SHA-256 后静默安装到 `%LOCALAPPDATA%\Programs\Argus`（不需要管理员权限），确认版本后自动打开 Argus。重复运行同一条命令即可升级；若 Argus 正在运行，安装程序会先请它退出。

卸载（保留 `%LOCALAPPDATA%\Argus` 中的数据）：

```powershell
$installer = irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/installers/argus.ps1
& ([ScriptBlock]::Create($installer)) -Uninstall
```

### Omarchy / Arch Linux

在 `/etc/pacman.conf` 末尾添加 `[r12a]` pacman 仓库（若已按顶部「Omarchy / Arch Linux：pacman 仓库 r12a」配好可跳过）：

```ini
[r12a]
SigLevel = Optional TrustAll
Server = https://github.com/ssdev-labs/homebrew-tap/releases/download/pacman
```

然后同步并安装 `argus-bot`（AUR 已有同名的 `argus` / `argus-bin`，包名写作 `argus-bot`）：

```sh
omarchy update
omarchy pkg add argus-bot
```

普通 Arch Linux 上使用 `sudo pacman -Syu argus-bot`。

- 装在 Omarchy 上时，运行一次下面这条命令为当前用户安装跟随主题的图标模板：

  ```sh
  /opt/argus/install.sh --omarchy-icons
  ```

- 之前从压缩包装到 `~/.local/lib/argus` 的用户，先卸载旧副本（数据保留），否则启动器仍会打开旧副本：

  ```sh
  ~/.local/lib/argus/install.sh --uninstall
  ```

  卸载旧副本会同时删掉旧的登录启动项；之前开过“登录时打开”的，装好新版后要在新版设置里重新打开。

升级随 `omarchy update`（或 `sudo pacman -Syu`）；卸载（保留数据）用 `omarchy pkg remove argus-bot`（或 `sudo pacman -R argus-bot`）。

## NoType

菜单栏语音输入、翻译与 Neo 语音助手，支持 Apple Silicon、macOS 14 或更新版本。

```sh
brew install --cask ssdev-labs/tap/notype
```

安装包直接下载自 [NoType GitHub Releases](https://github.com/yahuo/NoType/releases)，Homebrew 按 Cask 中固定的 SHA-256 校验。当前包使用 Apple Development 签名，未经过 Apple 公证；首次打开若被拦截，请在「系统设置 → 隐私与安全性」中允许 NoType。

Codex 功能需要有效的本机 Codex 登录。按使用的功能授予麦克风、辅助功能权限；Neo 离线唤醒还需要语音识别权限。

升级和卸载：

```sh
brew upgrade --cask notype
brew uninstall --cask notype
```

已经手动安装相同版本时，可用 `brew install --cask --adopt ssdev-labs/tap/notype` 纳入 Homebrew 管理。

## SSDEV 临时协助

### macOS

```sh
brew install --cask ssdev-labs/tap/ssdev-wecanfixeverything
```

使用完整的 cask 名称会自动添加此 tap，并且只信任指定的软件包。

当前 macOS 包使用临时签名。如果首次启动被 Gatekeeper 阻止，只移除这个 App 的隔离标记后再打开：

```sh
sudo /usr/bin/xattr -dr com.apple.quarantine "/Applications/WeCanFixEverything.app"
open "/Applications/WeCanFixEverything.app"
```

不要全局关闭 Gatekeeper。Homebrew 会在安装前按 Cask 中固定的 SHA-256 校验下载文件。

升级和卸载：

```sh
brew upgrade --cask ssdev-wecanfixeverything
brew uninstall --cask ssdev-wecanfixeverything
```

### Windows

在 Windows 10/11 x64 的 PowerShell 中运行：

```powershell
irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/installers/ssdev-wecanfixeverything.ps1 | iex
```

脚本固定到已发布版本，校验安装器 SHA-256 后静默安装到
`C:\Program Files\WeCanFixEverything`。安装器需要管理员权限，Windows 可能显示 UAC 或 SmartScreen 提示；重复运行同一命令即可升级。

卸载：

```powershell
$installer = irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/installers/ssdev-wecanfixeverything.ps1
& ([ScriptBlock]::Create($installer)) -Uninstall
```

## ssdev-cairn

### macOS

```sh
brew install --cask ssdev-labs/tap/ssdev-cairn
```

使用完整的 cask 名称会自动添加此 tap，并且只信任指定的软件包。

### Linux

先安装 Git、`curl`、`tar` 和 `sha256sum`，然后运行：

```sh
curl -fsSL https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/install.sh | sh
```

公开安装脚本会锁定至最新发布的 ssdev-cairn 版本，识别 amd64/arm64，使用
`checksums.txt` 校验 Linux 压缩包，并幂等安装到 `~/.local/bin`。如果该目录尚未
加入 `PATH`，脚本会输出需要执行的命令。重新运行同一条命令即可升级。

### Windows

先安装 Git for Windows，然后在 PowerShell 中运行以下命令：

```powershell
irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/install.ps1 | iex
```

公开安装脚本会锁定至最新发布的 ssdev-cairn 版本，使用 `checksums.txt` 校验所选的 Windows 压缩包，并以幂等方式更新用户的 `PATH`。

## 卸载

### Project 卸载

只停用当前 Git 项目，保留全局 Agent 集成和 `git-cairn` 二进制：

```sh
git cairn uninit .
```

也可以指定项目路径：

```sh
git cairn uninit /path/to/repository
```

### 全局卸载

清理所有已登记项目和全局 Agent 集成，但保留 `git-cairn` 二进制：

```sh
git cairn uninstall --all
```

### macOS 完整卸载

通过 Homebrew 安装时，使用 `--zap` 清理全部集成并删除二进制：

```sh
brew uninstall --cask --zap ssdev-cairn
```

普通的 `brew uninstall --cask ssdev-cairn` 只删除二进制，不会清理已登记项目和全局 Agent 集成。

### Linux 完整卸载

先清理全部集成，再删除安装器写入的二进制：

```sh
git cairn uninstall --all
rm "$HOME/.local/bin/git-cairn"
```

### Windows 完整卸载

使用公开安装脚本的 `-Uninstall` 参数：

```powershell
$installer = irm https://raw.githubusercontent.com/ssdev-labs/homebrew-tap/master/install.ps1
& ([ScriptBlock]::Create($installer)) -Uninstall
```

脚本会先执行全局集成清理，再删除安装目录和用户 `PATH` 中对应的安装项。

## 软件包

| 软件包 | 说明 |
| --- | --- |
| `argus` / `argus-bot` | 基于 Pi Roam 的个人 Bot 应用。 |
| `notype` | 菜单栏语音输入、翻译与 Neo 语音助手。 |
| `ssdev-wecanfixeverything` | 临时、定向、自动过期的远程排查通道。 |
| `ssdev-cairn` | 为 Git 提交信息添加本地 AI 编程上下文。 |

本仓库托管的发行标签带有产品前缀，因此可以分发多个独立版本管理的软件包。NoType 的安装包由其源仓库的 GitHub Releases 提供。每个可下载的分发物都在对应发行版本的校验文件中有一条记录。
