# 决策：独立打包 Neomacs，用 `app-editors/emacs` 满足 Emacs 依赖

## 正式版与 live

| 渠道 | `app-editors/emacs` 版本及槽 | `app-editors/neomacs` 版本及槽 |
|---|---|---|
| 正式版（`~amd64`、`~arm64`） | `31.1-r2:0.0-neomacs` | `0.0.23-r2:0.0`，固定 [v0.0.23](https://github.com/eval-exec/neomacs/releases/tag/v0.0.23) 对应的提交 |
| live（显式 `**`） | `31.1.9999:0.0-vcs-neomacs` | `9999:0.0-vcs`，跟踪上游默认分支 |

主包 PV 取官方 Release 标签去掉 `v` 的版本号，不再拼接日期。兼容包 PV 取构建
产物实际报告的 `emacs-version`。live 用 `31.1.9999`，高于 `31.1`，但不满足
`>=app-editors/emacs-31.2:*`。裸 `emacs-9999` 甚至会误满足 `>=app-editors/emacs-32:*`。

`emacs-common` 要求 Emacs ≥26.1，`ebuild-mode-1.91` 的构建和运行依赖要求 ≥27.2。
依赖中的 `:*` 允许任意槽，不取消版本下限。`eselect` 只决定运行哪个程序。

在没有预装 Emacs 的 amd64 环境中，用 `emerge -pvt app-editors/emacs:0.0-neomacs::neomacs-gentoo`
对照测试。两份兼容包只有文件名中的版本不同：

| 主树中可选的最高 GNU Emacs | 兼容包 `31.1` | 兼容包改为 `0.0.23` |
|---|---|---|
| `31.1-r6` | 另选 GNU `31.1-r6` | 另选 GNU `31.1-r6` |
| `30.2-r10` | 只选 Neomacs | 另选 GNU `30.2-r10` |
| 全部屏蔽 | 只选 Neomacs | 无法满足 `emacs-common` 的依赖 |

`31.1` 能满足依赖，但 Portage 对 `:*` 仍可优先选其他槽中更高的修订版。
屏蔽主树的 GNU Emacs 后，正式版和 live 均可与 `ebuild-mode-1.91` 一起解析。

参照 Gentoo GNU Emacs，正式版按系列分槽，live 在系列后加 `-vcs`。Neomacs 取主、次版本
作为系列，兼容包再加 `-neomacs`，以免与 GNU Emacs 共槽。模板把系列写成字面量，
生成器核对发行版的主、次版本。同一系列的补丁版本互相替换，不同系列和 live 可以并装。
发布 `0.1` 时保留 `0.0` 的正式版及其兼容包，不迁移旧正式版的槽。若两个系列报告相同的
`emacs-version`，用不同的兼容包修订号区分。`9999` 只跟踪一个上游分支。

本仓库只手工维护 `neomacs-9999.ebuild`。正式版是它的逐字节副本，CI 用 `cmp` 检查。
正式版按 `v${PV}` 获取源码，由 Manifest 校验。只有正式版在继承 `cargo` 前声明
`GIT_CRATES` 和测试关键词。live 从实际检出的锁文件解析依赖。
升级时，`scripts/generate-release.sh` 核对标签归档的提交，用 `pycargoebuild` 根据
`Cargo.lock` 刷新模板中的 Git 依赖和许可证，再原样复制。构建时不需要生成器。

`gentoo-zh` 从这里单向原样复制主包的正式版和 live ebuild，自行维护 Manifest、
包元数据、槽迁移和 nvchecker。只跟踪上游正式发布，不自动改名升级。两份主包都
只继承 Gentoo 主树 eclass。Emacs 兼容包及 `neomacs-compat.eclass` 只在本仓库维护。

## 包的职责

- 主包按槽安装 `neomacs-<槽>`、`neomacsclient-<槽>`、桌面入口和图标。
  `alternatives.eclass` 在默认命令缺失或失效时补链接。已有有效默认值时不切换。
  单装主包不依赖 `app-emacs/emacs-common`，因为后者有 `PDEPEND=">=app-editors/emacs-26.1:*"`。
- 兼容包依赖 `emacs-common` 和 `eselect-emacs`，正式版依赖
  `~app-editors/neomacs-0.0.23:0.0`，live 依赖 `~app-editors/neomacs-9999:0.0-vcs`。
  兼容包 `31.1-r2` 还要求主包至少为 `0.0.23-r2`，旧修订没有按槽命名的入口。
  `gui`、`jit`、`terminal`、`video` 用 `=` 同步。兼容包仅在启用 `gui` 时要求 `emacs-common[gui]`。
- 上游无条件编译 rustls 和 tree-sitter，主包不提供对应 USE 开关。兼容包保留
  `+ssl +tree-sitter` 并要求启用，供 Portage 匹配 Emacs 能力依赖。例如
  `scala-ts-mode` 要求 `>=app-editors/emacs-29[tree-sitter]`，删除声明会使匹配失败。
- `emacs-0.0-neomacs` 和 `emacsclient-emacs-0.0-neomacs` 分别链接到 `neomacs-0.0`
  和 `neomacsclient-0.0`，不经过独立命令的默认链接。`eselect emacs` 用完整的编辑器
  目标名作为客户端后缀。升级已选目标时重新 `set`，不覆盖 GNU 或另一槽的有效选择。
- `profiles/updates/4Q-2026` 只把原共槽的 live 版本移到 `-vcs` 槽。带版本条件的
  `slotmove` 迁移已装槽，不改写 `world` 中的旧槽约束；原 live 用户应显式重装对应的
  live 包并检查 `world`。Portage 按来源仓库应用迁移，`gentoo-zh` 须单独处理。

## 系统插件的加载顺序

[v0.0.23 的加载器](https://github.com/eval-exec/neomacs/blob/v0.0.23/crates/neovm-eval/src/emacs_core/lisp/load/mod.rs#L6429-L6505)
会查找 `/usr/share/emacs/site-lisp` 和运行时根目录的 `site-lisp`，并支持 `EMACSLOADPATH`。
`subdirs.el` 负责展开插件目录。Gentoo 把 `site-start.el` 放在 `/etc/emacs`，所以兼容包
在 `/usr/share/neomacs/<槽>/site-lisp/` 下给它建相对链接。它加载 `site-gentoo.el`，
[执行时间早于 `early-init.el`](https://github.com/eval-exec/neomacs/blob/v0.0.23/lisp/startup.el#L1557-L1574)。

旧启动器的 `-l site-gentoo` 在用户初始化之后才执行，导致直接调用插件函数时尚未注册
autoload，尽管手动 `require` 已能找到插件。手动加 `-L` 还会把 `-Q` 排除的目录加回来。
现在由上游处理参数：`--no-site-file` 保留目录，`--no-site-lisp` 和 `-Q` 跳过系统目录。

## 对照上游发行包

- 官方 [归档](https://github.com/eval-exec/neomacs/blob/v0.0.23/scripts/package-release.sh#L162-L185)、
  [DEB](https://github.com/eval-exec/neomacs/blob/v0.0.23/scripts/package-deb.sh#L117-L131)、
  [RPM](https://github.com/eval-exec/neomacs/blob/v0.0.23/scripts/package-rpm.sh#L125-L140) 和
  [macOS](https://github.com/eval-exec/neomacs/blob/v0.0.23/scripts/package-macos-app.sh#L263-L282)
  都提供客户端并用 `cp -a` 保留 Lisp 时间戳。Gentoo 用 `newbin` 安装带槽名的客户端，
  `insopts -m0644 -p` 让 `doins` 保留时间戳和统一权限。否则复制顺序会让 `.el`
  看起来比 `.elc` 新，哪怕只差一毫秒，加载器也会警告。
- 真实程序与 pdump 在 `/usr/libexec/neomacs/<槽>/` 配对。启动器固定 `NEOMACS_RUNTIME_ROOT`
  为 `/usr/share/neomacs/<槽>/`，避免从另一个槽启动时继承错误的 Lisp 目录。
  上游顶层 [leim](https://github.com/eval-exec/neomacs/blob/v0.0.23/leim/README) 是生成输入；
  运行时需要的是已安装的 `lisp/leim`。不把构建工具和输入字典放进用户的 `PATH`。

## 显示与视频

- `gui` 是全局 USE，不是 profile。与主树 GNU Emacs 一样，默认值交给 profile。
  amd64 和 arm64 的基础 profile 不启用它，`desktop` 默认启用 `gui X wayland opengl vulkan`。
  从强制 GUI 的旧版本升级时，非桌面 profile 需要显式选择图形支持。
- 上游[显示运行时](https://github.com/eval-exec/neomacs/blob/v0.0.23/crates/neomacs-display-runtime/Cargo.toml#L20-L23)
  无条件编译 `winit` 和 `wgpu`。`-gui` 让启动器加 `-nw`，不装桌面入口和图标，
  不要求显示库、加载器和 GStreamer。Fontconfig、FreeType 和 GLib 仍是 ELF 链接依赖。
  Linux 的字体设置使用 GIO，与视频无关。桌面 profile 下 `dbus[X]` 等仍可间接要求 X11。
  `terminal` 选择内嵌终端 `neo-term`，不决定编辑器能否在 TTY 中运行。
- 图形库按上游 [Linux 动态加载清单](https://github.com/eval-exec/neomacs/blob/v0.0.23/scripts/lib/linux-dlopen-runtime.sh)
  和各后端的调用路径放进 `RDEPEND`。`X` 需要 X11、XCB、Xi、Xfixes 及
  `libxkbcommon[X]`。Wayland 需要客户端库及 `libxkbcommon`。Xrender 探测可失败。
  `opengl` 需要 EGL，`vulkan` 需要对应窗口系统的 Vulkan 加载器。驱动由用户配置。
- 单选时启动器用 `-d` 和 `WGPU_BACKEND` 设置首选后端，保留用户的显式选择。
  同时启用时由上游自动选择。这些开关不移除 Rust 后端，也不禁止其他包安装相同的库。
- `+video` 是 GUI 的子选项，类似主树 Emacs 在 X 分支下使用 `+xpm`。
  需要内嵌视频的依赖应写 `[gui,video]`，不能只看 `[video]`。`-gui` 或 `-video`
  任一项都会移除视频特性及 GStreamer 依赖。反之，`gst-plugins-base` 自身的 USE
  可能再引入 Mesa 或 X11。

## 构建差异

- 两个 overlay 的正式版共用 [gentoo-deps](https://github.com/gentoo-zh/gentoo-deps)
  按 `${P}` 发布的 crates.io 归档。`0.0.23` 的 845 个独立 `.crate` 会触发
  `cargo.eclass` 的 300 项 QA 警告。归档由 Manifest 校验，不需要启用 gentoo-zh。
  `9999` 的锁文件随提交变化，不能复用正式版归档；单独复制 live ebuild 即可使用。
- Git 源仍由 `GIT_CRATES` 分别固定。自 v0.0.23 起，
  `winit` 也进入了 `[patch.crates-io]`。仅有 `cargo.eclass` 的 Git 源重定向时，
  `cargo metadata --offline` 仍尝试获取 `winit`。将直接补丁改为已解包的本地路径
  后，锁文件中的包名和版本不变。live 在 `src_unpack` 通过 `git-r3` 和
  `cargo_live_src_unpack` 获取并缓存依赖，不需要这些路径改写。
- Linux 的 `xtask` 即使指定 `--skip-build` 也会检查 GStreamer 链接。
  `-gui` 或 `-video` 时反向检查，仍执行指纹写入、pdump 生成和字节编译。

## 历史记录：单包方案

以下为原单包方案的决策和实验记录。历史路径、发布流程和验收结果仅适用于对应快照。

目标：让 overlay `neomacs-gentoo` 提供一个由 Neomacs 源码构建的
`app-editors/emacs` ebuild，使 `>=app-editors/emacs-${NEED_EMACS}:*` 依赖可解析，
并让 `/usr/bin/emacs` 通过 eselect 指向 Neomacs。Neomacs 项目目标是**完整替代
GNU Emacs**，本仓库的打包以此为目标，但每一步以实测为准，不超前宣称兼容。

## 被否决的方案

| 方案 | 结论 |
|---|---|
| `PROVIDE="app-editors/emacs"` | 不可行。旧式 PROVIDE virtual 已在 EAPI≥7 移除并被仓库禁止。与仓库无关，任何 ebuild 都不能用。 |
| `virtual/emacs` + 消费者改 `||` | 工作量更大且更脆弱。主树有 238 个非 elisp ebuild 与约 485 个 `app-emacs/*`（经 `elisp.eclass`）硬依赖 `app-editors/emacs` atom，逐包修补不现实。 |
| `package.provided` 本机豁免 | 不建立真实依赖边，depclean 有风险；是全局声明而非按消费者豁免。仅适合临时本机跳过，不是仓库方案。 |
| 保留 GNU Emacs 作构建器 + Neomacs 日常用 | 最省事，但不满足"不再因依赖拉 GNU Emacs"的目标。 |

## 核心认知：两套独立机制

让依赖**解析**与让 `/usr/bin/emacs` **实际运行** Neomacs 是两套独立机制：

- `elisp.eclass:73–74` 同时注入 `RDEPEND` 与 `BDEPEND`（`>=app-editors/emacs-${NEED_EMACS}:*`）。
- `elisp-common.eclass:204,210,304–309` 在消费者**构建期**固定调用未加版本的
  `/usr/bin/emacs`（`-batch -q --no-site-file`、`batch-byte-compile`）。

因此光满足 atom 不够：还必须提供一个**可工作**的 `emacs-<digit>*` 可执行文件，
经 eselect 接到 `/usr/bin/emacs`。否则会出假阳性——依赖由 GNU 满足、命令却跑
Neomacs（或反之），测试"通过"却没真正验证 Neomacs。

## 实测结论（本机核验）

- `eselect emacs` 用 glob `/usr/bin/emacs-[0-9]*` 发现目标
  （`/usr/share/eselect/modules/emacs.eselect:35–36`）→ `emacs-31-neomacs` 可发现，
  `emacs-neomacs` 不可。切换用完整目标名（`:117–126`）。
- `eselect` **拒绝**非 symlink 的 `/usr/bin/emacs`（`:241–242,274–275`）→
  ebuild 不得自带 `/usr/bin/emacs`，由 `eselect emacs update ifunset` 建立。
- `9999` **能**满足 `>=app-editors/emacs-31:*`（本机 `match_from_list` 实测；
  `portage/dep/__init__.py:3087–3103`）。但不推荐——它会满足一堆未验证的未来最低版本。
- `cargo_live_src_unpack` 要求 PV 含 `9999`（`cargo.eclass:600–604`）→
  固定版本快照必须用固定源码归档 + `cargo_src_unpack` + 离线 Cargo 输入。
- `IDEPEND` 自 **EAPI 8** 起（`portage/eapi.py:304`）。
- 版本矛盾：当前 checkout `57eebb9…` 的 `eval.rs` 写 `31.0.50`；已安装包
  `EGIT_VERSION=7c197e0…` 实测报告 `31.0.90`。**两套不同产物，不能互相作证。**

## 裁决的打包决策

- **SLOT=`31-neomacs`**：合法 SLOT，`:*` 接受任意 SLOT，可与 GNU `SLOT=31` 并存回退。
  不用 `SLOT=31`+宽 `!!` blocker（同 SLOT 本就替换关系，宽 blocker 与回退冲突）。
  SLOT 不自动隔离文件 → 用 Neomacs 专属 libexec/runtime 路径；内部仍叫
  `neomacs`/`neomacs.pdump`（`load.rs:2516–2534` 按可执行名找 dump）。
- **PV**：固定快照 `31.0.XX_pYYYYMMDD`。PV 取**该快照实际构建产物**报告的版本，
  禁止 sed 造假、别拿 grep eval.rs 当验收。固定 SHA + 离线 cargo 输入。
- **site 集成**：复用 `app-emacs/emacs-common`（装 `subdirs.el`、
  `/etc/emacs/site-start.el`、regen）。Neomacs **能**加载 site-gentoo——缺的是默认
  路径，不是能力：加 `EMACSLOADPATH` 后 `-batch -q` 实测自动加载 `site-gentoo` 并
  找到 ebuild-mode；`--no-site-file` 按预期不加载。`EMACSLOADPATH` 是已验证的
  最小桥接。有自己的 site fragment 时才 inherit `elisp-common`；**永不 inherit
  `elisp`**（会注入依赖 + 覆盖 phases）。
- **wrapper**：装 `/usr/bin/emacs-31-neomacs`（regular file，导出
  `NEOMACS_RUNTIME_ROOT`），不拥有 `/usr/bin/emacs`。切换：
  `eselect emacs set emacs-31-neomacs`。副作用：eselect 会先删再建 companion 链接，
  选 Neomacs 会移除 GNU 的 `/usr/bin/emacsclient` 链接。
- **IUSE**：只声明已验证的内置功能；`imagemagick` 等未实现的**不声明**（相关
  消费者解析失败 = 已知不支持，写 elog）。不因 Cargo 含库就虚报 ssl/gui/tree-sitter。

## 首个里程碑（go/no-go）：本机依赖闭包端到端试验

只验本机真实使用的 5 个包（`/etc/portage/sets/gentoo-package`）：
`ebuild-mode`、`ebuild-run-mode`、`emacs-ebuild-snippets`，外加 `tty-format`、
`yasnippet`。

验收用**同一源码快照**的 binary + pdump + runtime tree：

1. 按 eclass 参数完成版本探测与真实 `.el` 字节编译。
2. 加载新生成 `.elc`，验证 ebuild-mode/snippets 基本激活。
3. 验证正常 site 启动与 `--no-site-file` 行为。
4. 记录实际执行路径，禁止 GNU 回退掩盖结果。

当前阻塞：当前 checkout 二进制启动即 `exit 101 / pdump fingerprint mismatch`
（`main.rs:1995–2004`）——产物不配套。旧已装 Neomacs 加 `EMACSLOADPATH` 后 5 包
编译+激活成功（可行性证据，非最终验收）。

**通过前不提交任何可安装 ebuild 或仓库骨架。**

## 里程碑实验结果（已执行，通过）

`cargo xtask fresh-build --release --skip-build --bin-dir target/release
--runtime-root <repo>` 完整跑完后 binary/pdump 配套：

- **fingerprint mismatch 根因**：`neomacs` binary 内嵌
  `NEOMACS_PDUMP_FINGERPRINT_RECORD` 占位符
  `NEOMACS_PDUMP_FINGERPRINT_SLOT!!`，由 `xtask
  patch_primary_executable_fingerprint` 就地写成 sha256(normalized binary)；
  pdump 以 `<stem>-<binfp>.pdump` 命名。binary 变了而 pdump 未重建 →
  binary 期望的 fp ≠ pdump 里存的 fp。**非 Elisp 兼容性问题**，跑完整个
  fresh-build（patch → dump）即配套。当前 binary fp=`857054…`，对应
  `neomacs-857054….pdump` 生成成功。
- **emacs-version 实测 `31.0.50`**（非 31.0.90）→ PV 应为
  `31.0.50_pYYYYMMDD`，见「版本矛盾」。
- **5 包闭包（eclass 参数 `-batch -q --no-site-file -L . -f batch-byte-compile`）**：
  ebuild-mode / ebuild-run-mode / ebuild-snippets / tty-format / yasnippet
  的 9 个 `.el` 全部 byte-compile 成功（9 `.elc`）。`require` 5/5 成功，
  `ebuild-mode` `fboundp=t`。`--no-site-file` 正确抑制 site 加载。
- **go/no-go 通过**：可做 ebuild。

## 修正：EMACSLOADPATH 不生效（对当前快照）

oracle 称 `EMACSLOADPATH` 是已验证桥接——**对当前 checkout 失实**：load-path
仅硬编 `<runtime>/lisp` + `BOOTSTRAP_LOAD_PATH_SUBDIRS` 子目录
（`load.rs:4174,4529,985`），源码中**无 EMACSLOADPATH 读取**。该 claim 来自
旧安装版本，两套产物不能互证。

实测可行的桥接（当前快照）：

- `-L DIR` flag 生效（prepend/append load-path）。
- 顶层 `-L /usr/share/emacs/site-lisp` 后 `(load "site-gentoo.el")` 成功
  （`sg:t`）；site-gentoo 内每个 `50*-gentoo.el` fragment **自
  `add-to-list load-path`**，子目录自动接入，无需逐一 `-L`。
- 因此 wrapper 需 `-L <site-lisp 根>` + `-L 每个子目录`（复刻 GNU
  `subdirs.el` 展开，见下）+ **条件** `-l site-gentoo`（仅当无
  `-Q`/`--no-site-file`/`--no-site-lisp` 时）。
- 长期解在上游：实现 site-start.el / subdirs.el / EMACSLOADPATH 机制，
  取代 wrapper 桥接。属 upstream gap，记入 experiment 而非 ebuild 硬编码。

## ebuild 实测记录（emacs-31.0.50_p20260920）

- `unpack` 通过：3 distfile 校验解包；`GIT_CRATES` cosmic-text checkout 进
  WORKDIR；cargo config 生成 `[patch.'git-uri']` 指向本地 checkout。
- **cosmic-text 离线 bug**：它在 workspace `[patch.crates-io]` 里是
  `git = ...` 依赖；offline 下 git source 不能 fetch → src_prepare 把该行
  sed 改写为 `path = "${WORKDIR}/cosmic-text-<commit>"`（同 gentoo-zh/codex
  先例），并 grep 断言生效。
- `compile` 通过：`cargo_src_compile -p neomacs` + `cargo xtask fresh-build
  --skip-build`（patch fp → dump），1704 个 lisp 全量 byte-compile 成功。
- **wrapper argv 顺序教训**：`set --` 是 prepend。第一版用
  `--eval (load site-gentoo.el)` prepend 会落到所有 `-L` **之前**执行 →
  load-path 未建即 load → file-missing。修正：用 `-l site-gentoo`，构造
  argv 顺序 `-L根 -L子* -l site-gentoo <用户args>`（先 `-l` prepend，再循环
  prepend `-L子`，最后 prepend `-L根`），对应 GNU site-start 在 init 之前。
- wrapper 四组合实测（拷 image 到测试 prefix）：裸跑 `sg:t` + ebuild-mode
  激活；`--no-site-file` 下 `sg:nil` 但 site-lisp 子目录仍 `-L` 在
  load-path（GNU `subdirs.el` 语义：site init 跳过 ≠ 子目录消失），
  require ebuild-mode 成功；`--no-site-lisp` 干净；`--no-site-file`
  version probe `31.0.50`。与 eclass `elisp-compile`（`--no-site-file` +
  `-L .`）天然兼容。
- **非 root `ebuild` CLI 假象**：`newbin`/`dobin` 在非 root 下 `chown` 失败
  报 `dobin failed`，image 内容实际已生成正确；die 会中断后续 `doins` 使
  runtime tree 看似缺失。真 `emerge`（portage/root）无此限制，ebuild 无需改。

## 发布/维护流程

- `SRC_URI` 指向 `github.com/xz-dev/neomacs-gentoo/releases/download/${P}/
  ${P}-crates.tar.xz`。crates tarball 由
  `pycargoebuild -w --crate-tarball-path <path>` 在 `neomacs-bin/` member
  目录生成（约 60M/709 crates），需手动上传到该 release；本机 distdir 副本
  只够本地 merge。
- 每次 bump `NEOMACS_COMMIT`/PV：重新生成 crates tarball + 重算
  `cosmic-text` rev（若变）+ 重新 `ebuild ... manifest`。
- `ebuild ... manifest` 需要 3 个 distfile 在 `${DISTDIR}`：`${P}.gh.tar.gz`
  （neomacs archive）、`${P}-crates.tar.xz`、`cosmic-text-<commit>.gh.tar.gz`。

## 真 merge 实测（已完成）

`emerge =app-editors/emacs-31.0.50_p20260920::neomacs-gentoo` 完整装到系统：

- `/usr/bin/emacs-31-neomacs`（wrapper）+ `/usr/libexec/emacs/31.0.50_p20260920/
  {neomacs,neomacs.pdump}` + `/usr/share/emacs/31.0.50_p20260920/{etc,lisp}`。
- `eselect emacs list` 两目标并存：`emacs-31`（GNU，仍选中）、
  `emacs-31-neomacs`。`/usr/bin/emacs` 仍指 GNU（`update ifunset` 不抢）。
- 与 GNU `app-editors/emacs-31.1-r1:31` 同 slot 共存，vdb 双双注册。
- 意外彩蛋：merge 触发 **Doom Emacs init 重建**（`init.31.1.el`）——系统已
  把 neomacs 当 emacs-31 跑 doom sync，是 site 集成生效的旁证。
- 实机验证：wrapper 裸跑 `sg:t`+ebuild-mode 激活；`--no-site-file` 下
  `ebuild-mode.el` byte-compile 出 96KB `.elc` 且 require 成功。

切换/回退：`eselect emacs set emacs-31-neomacs` / `eselect emacs set emacs-31`。

## 后续：卸 GNU + bump 31.1（已完成/进行中）

- **卸 GNU**：`app-editors/emacs::gentoo` 写进 `/etc/portage/package.mask/
  neomacs-only`，`emerge --depclean =app-editors/emacs-31.1-r1:31::gentoo` 删
  掉 GNU（depclean 选高版本候选，mask 让 Neomacs 成唯一可选项）。卸载后
  `eselect` 只剩 `emacs-31-neomacs`，全局 depclean 预演无未满足依赖。
  `@editer`/`virtual/editor`/app-emacs 全由 Neomacs 满足。`emacs-daemon`
  包保留但服务未启用；`emacsclient` 缺失待上游（新 commit 已出现
  `neomacsclient` binary target，缺口在收敛）。
- **bump 到 `a0caa542`（PV 31.1）**：上游重构 `neovm-core`→`crates/` 且
  `frame-initial-p` 已含 terminal 分支（提交 `85b28b131`，我们独立实现的
  PR #408 被取代后关闭）。`gnu_emacs_version!(31,1)` → 实测 emacs-version
  `31.1`。
- **crate 供应链改 pycargoebuild 直生**（弃自托管 tarball）：新 Cargo.lock
  有 3 个 git 源（cosmic-text、freetype-sys、winit master→13 个 workspace
  member）。`pycargoebuild crates/neomacs` 直出 `CRATES`（844）+ `GIT_CRATES`
  （14），ebuild `SRC_URI` 只剩 `${P}.gh.tar.gz` + `${CARGO_CRATE_URIS}`。
  `[patch.crates-io]` 只 cosmic-text+freetype-sys 需 sed→path；winit 在
  `[dependencies]` 由 eclass GIT_CRATES 自动 patch，不可 sed。
- **xtask locale bug（上游，已记）**：`verify_built_product` grep
  `readelf --dynamic` 的英文 `Shared library: [libgst`。zh_CN locale 下
  readelf 输出中文 `共享库`，契约检查误报 `GStreamer linkage present:
  false` 虽实际已链接。ebuild `src_compile` 用 `LC_ALL=C cargo xtask
  fresh-build` 绕过；上游应改 `Command::new("readelf").env("LC_ALL","C")`
  或 grep `libgst` 裸串。可归 PR。
- `S`：`${WORKDIR}/neomacs-${NEOMACS_COMMIT}`（codeload archive 顶层名，
  区别于 `gh api tarball` 的 `eval-exec-neomacs-<短sha>`）。
