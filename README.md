# dev-env

Ubuntu 个人开发环境。Nix 和独立版 Home Manager 安装用户软件，Git 同步可直接编辑的配置，不需要换成 NixOS。支持 x86_64 Ubuntu 22.04、26.04、26.10，按 `/etc/os-release` 选择版本。

## 首次部署

```bash
git clone https://github.com/Dovahkiin9900/dotfiles.git ~/dev-env
cd ~/dev-env
./setup.sh --plan
./setup.sh
```

使用普通用户运行。脚本按需通过 sudo 安装缺少的 APT 包，不换源、不生成 SSH 密钥。没有 Nix 时会询问是否运行官方多用户安装器；若提示找不到 Nix，请新开终端再运行一次原命令。首次构建需要访问 GitHub 和 Nix 缓存。

| 命令 | 用途 |
| --- | --- |
| `./setup.sh --plan` | 查看系统版本、APT 清单和仓库位置，无需 Nix |
| `./setup.sh --check` | 求值三个配置，检查依赖和链接源，不安装软件 |
| `./setup.sh --build` | 构建当前用户环境，不激活 |
| `./setup.sh --switch` | 重建并激活，不安装系统包或初始化雾凇 |
| `./setup.sh --backup` | 完整部署，允许备份冲突文件，先阅读下方迁移说明 |

## 已有环境迁移

1. 先用 Git 或独立备份保存原配置，核对 [文件映射](configs/links.json)。脚本不自动合并旧配置。默认遇到内容不同的普通文件会停止激活；APT 安装等较早的步骤不会撤销。
2. 如果原配置有需要保留的修改，先合入 `configs/`。确认后用 `./setup.sh --backup`，备份位于原文件旁，后缀为 `.dev-env-时间戳`。旧版 Oh My Tmux 主链接也会备份。遇到其他冲突软链接请先检查并手动移走，不要覆盖来源文件。
3. 没有 `~/.zshrc` 时脚本使用 [Zsh 入口](configs/zsh/zshrc)。已有文件不会被替换。建议将 Conda、专属路径等移到 `~/.zshrc.local`，备份原 `.zshrc`，再用该入口替换，避免重复加载 Oh My Zsh。脚本不改变默认登录 Shell。
4. 启动 Fcitx5 并添加 Rime，重新部署雾凇。已有 `~/.local/share/fcitx5/rime` 但缺少 `rime_ice.schema.yaml` 时，脚本不会覆盖目录，请先备份、迁移个人内容。首次启动 `nvim` 需要联网安装 lazy.nvim 和插件。按 [验收清单](Todo.md) 检查。

## 日常同步

链接使用 `mkOutOfStoreSymlink`。修改 `~/.config/ghostty/config.ghostty` 后，在 `~/dev-env` 运行 `lazygit` 查看、提交并推送。其他机器 `git pull --ff-only` 后重载应用即可。编辑器若用新文件替换了链接，用 `readlink -f` 核对，先合并差异再重新部署。不要移动已激活的仓库。

新增文件时在 `configs/` 创建源文件，并更新 `configs/links.json`。键为相对家目录的目标，值为相对 `configs/` 的源文件。只在有差异时新增覆盖文件，例如 `configs/ubuntu-22.04/ghostty/config.ghostty`。修改映射、软件清单或新增覆盖后运行 `./setup.sh --check` 和 `./setup.sh --switch`。脚本以实际仓库路径、当前用户和家目录求值，请不要直接运行无参数的 `home-manager switch`。

## 软件与边界

- [软件清单](modules/packages.nix)：lazygit、Neovim、tmux、Ghostty、Gohu Nerd Font、Zsh、zoxide、Starship、Node.js、pnpm 等。Starship 仅安装，不覆盖 robbyrussell 主题。Git 使用本机身份配置。
- [Zsh 片段](configs/zsh/shell.zsh)：保留 `~/.local/bin`、Oh My Zsh 的 Git 插件和主题。根据命令是否可用启用 pnpm 路径与 zoxide。机器专用设置不进入 Git。
- APT 管理 Git、构建依赖、Fcitx5、Rime 和系统 Zsh，仅 VMware 安装 `open-vm-tools-desktop`。不自动卸载已有软件。用 `type -a` 检查同名命令优先级。
- 只跟踪 Rime 自定义设置，不同步学习数据。Oh My Tmux 主文件来自锁定的上游版本，只编辑 `tmux.conf.local`。不接管 RSCode、Conda 或 SSH 密钥。
- Home Manager、其 Nixpkgs 输入及 Oh My Tmux 由 `flake.lock` 锁定。升级时修改 `flake.nix` 中对应的上游提交，再用 `nix --extra-experimental-features 'nix-command flakes' flake lock` 刷新锁文件，检查差异并重新构建。APT 与插件下载不由此锁文件控制。

## 恢复

用 `home-manager generations` 查看历史版本，执行对应 `/nix/store/...-home-manager-generation/activate` 恢复已构建的用户环境。仓库中可写配置的内容需用 Git 单独恢复。恢复首次部署前的独立文件时先撤销 Home Manager 对该路径的管理，再把备份移回；APT 和本机 Zsh 入口不随环境版本回滚。
