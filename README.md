# Rime 个人配置

用 Git 子模块固定[雾凇拼音](https://github.com/iDvel/rime-ice)版本，用 Bash 将个人配置打包到同一个 ZIP。以下命令在 MSYS2 Bash 的仓库根目录执行。

## 首次构建

```bash
pacman -S --needed git zip unzip
git submodule update --init --recursive
mkdir -p custom
bash scripts/build.sh
```

构建脚本每次都会重建 `dist/Rime/` 和 `dist/rime-config.zip`。不要直接在产物中修改配置。ZIP 根目录就是 Rime 用户目录的内容，包含上游 LICENSE。

## 添加个人配置

将个人文件放入 `custom/`，保持与 Rime 用户目录相同的相对路径。Git 不跟踪空目录，缺少该目录时仍可构建上游配置。

| 文件 | 用途 |
| --- | --- |
| `custom/default.custom.yaml` | 输入方案、候选数和快捷键 |
| `custom/rime_ice.custom.yaml` | 雾凇拼音方案补丁 |
| `custom/weasel.custom.yaml` | 小狼毫外观 |
| `custom/lua/` | 自定义插件，需在方案中引用 |
| `custom/custom_phrase.txt` | 替换上游短语文件 |

脚本先复制上游资源，再按路径覆盖同名文件。Rime 在重新部署时应用 `*.custom.yaml` 补丁。本地构建会包含未提交且未被 Git 忽略的文件，Actions 只能读取已提交的内容。提交和分享前请检查个人短语与隐私数据。

```bash
bash scripts/build.sh
git add -- custom/
git diff --cached --stat
git commit -m "feat: 更新个人输入法配置"
```

## 安装到小狼毫

先备份用户目录，默认位置为 `%APPDATA%\Rime`。将 `dist/Rime/` 内的文件复制到用户目录，留意同名文件，尤其是 `custom_phrase.txt`。保留原有用户词典和同步数据，然后从小狼毫托盘菜单执行「重新部署」。

构建会检查必要文件和 ZIP 完整性。配置能否加载、词典能否编译需要在重新部署后确认。

## 更新雾凇拼音

```bash
git submodule update --remote upstream/rime-ice
git diff --submodule=log
bash scripts/build.sh
```

如果上游调整了 `recipe.yaml` 中的安装目录，检查 `scripts/build.sh` 的复制列表。部署测试通过后再记录新版本。

```bash
git add -- upstream/rime-ice
git commit -m "feat: 更新雾凇拼音版本"
```

在其他电脑同步主仓库后，执行 `git submodule update --init --recursive` 检出对应版本。

## GitHub Actions

首次推送前，将自己的空 GitHub 仓库添加为远程仓库。请替换下面的用户名和仓库名。

```bash
git remote add origin https://github.com/YOUR_USERNAME/rime-config.git
git push -u origin main
```

推送到 `main`、向 `main` 发起拉取请求或手动触发工作流时，Actions 会构建并保留产物 30 天。推送以 `v` 开头的标签时，工作流还会将同一个 ZIP 发布到 GitHub Releases。

```bash
git tag -a v1.0.0 -m "发布首个配置版本"
git push origin v1.0.0
```
