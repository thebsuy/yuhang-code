# 用 Git 仓库管《余航》：日常流程

## 一、三个位置，先认清

| 位置 | 是什么 | 命令 |
| --- | --- | --- |
| 工作区 | 你正在改的文件（`res://` 里的东西） | 编辑器里保存 |
| 本地版本库 | 本机的 `.git`，一次「提交」= 一个快照，可随时回退 | `git commit` |
| 远端（GitHub） | `github.com/thebsuy/yuhang-code` 上的备份与新机器同步源 | `git push` |

提交只是本地记账，不联网；推送才把快照上传。两者分开，所以断网也能正常工作、攒几次再推。

## 二、每次写完代码的标准动作

1. 工程根目录（`D:\vibe project\yuhang`）双击 **`同步到GitHub.cmd`**，或命令行：

   ```powershell
   .\tools\git-sync.ps1 -Message "加入船员与舱室数据"
   ```

   脚本做三件事：`git add -A`（把改动放进暂存区）→ `git commit`（写快照）→ `git push`（上传）。

2. 只想在本地留个快照、不想上传：加 `-NoPush`。
3. 想先看改了什么再决定：

   ```powershell
   git status            # 哪些文件改了
   git diff              # 具体改了什么
   git log --oneline -5  # 最近 5 次提交
   ```

## 三、提交信息的写法

一行说清「这次做了什么」，方便以后搜：

- 好：`加入船员系统与舱室数据`
- 好：`修复采矿场的产出结算`
- 差：`更新`、`改了一下`

## 四、什么时候提交

一个能独立验收的小功能、一处修好的 bug、一次平衡性调整 —— 就提交一次。别攒一星期，
一次提交混着十件事，回退时就没法只退其中一件。

## 五、想试危险改动时用分支

```powershell
git switch -c fight-rework     # 开一条新分支做实验
git switch main                # 回到主线
git merge fight-rework         # 满意就合回主线
git branch -d fight-rework     # 删掉实验分支
```

主线（`main`）始终保持可运行；实验失败直接丢掉分支，主线不受影响。

## 六、后悔药

```powershell
git restore <文件>             # 丢掉某个文件未提交的改动
git revert <提交号>            # 撤销某次已提交的改动（留记录，最安全）
git reset --hard <提交号>      # 强行回到某个提交（会丢之后未推送的提交，慎用）
```

## 七、这台机器之外

- 换电脑/重装：`git clone https://github.com/thebsuy/yuhang-code.git`，装好 Godot 4.8 直接打开。
- GitHub 网页端能看到每次提交的差异，出问题时对照「哪次提交引入的」非常好用。
- 在 GitHub Copilot 桌面端的仓库页可以看文件、发起 Pull Request、按分支开会话。

## 八、`.godot/` 不要提交

那是 Godot 的导入缓存，跟着机器走，`.gitignore` 已忽略。重新打开工程时编辑器会自己重建。

## 九、第一次推送要做的一次性动作

远端仓库已配置为 `origin`。首次推送会弹一次 GitHub 登录窗口，授权后凭据存进 Windows
凭据管理器，之后 `git push` 不用再登录。

## 十、仓库对象格式（2026-12-19 已处理）

GitHub 上的 `yuhang-code` 仓库使用 SHA-256 对象格式，本机仓库与已配置的 `origin` 也已统一为 SHA-256，
直接 `git push` 即可。远端原先的旧嵌套布局保存在 `backup/old-main-2026-12-14` 分支。
