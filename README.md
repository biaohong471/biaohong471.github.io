# 星屑童话馆 · biaohong471 的奇幻童话博客

基于 **Hugo 0.173.0 + PaperMod 主题** 搭建，叠加了一层专门定制的「星屑童话」皮肤（深夜星蓝紫配色、流金标题、星空 Canvas 与流星、发光水母与飞碟小外星人、阅读星轨、霞鹜文楷字体），通过 GitHub Actions 自动部署到 GitHub Pages。

- 站点地址（部署后）：https://biaohong471.github.io
- 默认主题：夜幻深色，右上角月亮按钮可切换到「晨曦」浅色
- 已内置：站内搜索、分类、标签、归档、文章目录、代码一键复制、阅读进度条、响应式手机布局、giscus 评论开关

---

## 一、目录结构

```
biaohong471.github.io/
├─ .github/workflows/hugo.yml        # 推送后自动构建并发布到 GitHub Pages
├─ archetypes/                       # hugo new 用的文章模板
│  ├─ posts.md                       # 新建文章（带封面、目录等字段）
│  └─ default.md
├─ assets/css/extended/fantasy.css   # 奇幻童话皮肤（配色变量、星空、卡片、排版都在这里）
├─ content/
│  ├─ about.md                       # 关于页
│  ├─ archives.md                    # 归档页（layout: archives）
│  ├─ search.md                      # 搜索页（layout: search）
│  └─ posts/                         # 全部文章（6 篇示例：4 篇童话 + 1 篇设定 + 1 篇书单 + 建站记）
├─ layouts/_partials/
│  ├─ extend_head.html               # 加载霞鹜文楷字体（CDN，失败自动回退系统字体）
│  ├─ extend_footer.html             # 星空 Canvas（星星/流星/发光水母/飞碟小外星人）+ 阅读进度星轨
│  └─ comments.html                  # giscus 评论区（填了 ID 才显示）
├─ static/images/                    # 封面图（1600×900 JPG）、徽章 logo、站点图标
├─ themes/PaperMod/                  # 主题源码（已随工程附带，不依赖子模块）
├─ hugo.toml                         # 全站配置
├─ .gitignore
└─ README.md
```

---

## 二、10 分钟上线

本目录已经初始化好 Git（分支 `main`）并完成了首次提交，你只需要把它推到 GitHub：

1. 在 GitHub 网页右上角 **New repository**，仓库名必须填 **`biaohong471.github.io`**，可见性选 **Public**，不要勾选任何初始化文件（README / .gitignore 都不要），点 Create。
2. 在本目录打开 PowerShell，执行：

   ```powershell
   git remote add origin https://github.com/biaohong471/biaohong471.github.io.git
   git push -u origin main
   ```

   首次推送会弹出 GitHub 登录（浏览器授权即可；也可以在 GitHub → Settings → Developer settings 生成 Personal Access Token 当作密码）。
3. 打开仓库页面 → **Settings → Pages** → Build and deployment → **Source 选 `GitHub Actions`**（只需设置这一次）。
4. 打开仓库的 **Actions** 标签页，等待 `Deploy Hugo site to Pages` 这个工作流跑完变绿（约 1～2 分钟）。
5. 浏览器访问 **https://biaohong471.github.io** 即可看到博客。首次签发 HTTPS 证书可能要几分钟，稍等刷新即可。

> 仓库里预置的 Git 身份是 `biaohong471` / `biaohong471@users.noreply.github.com`，想换成自己的真实邮箱可以执行：
> `git config user.name "你的名字"` 和 `git config user.email "你的邮箱"`。

---

## 三、写一篇新文章

### 最省事：一键脚本 `new-post.ps1`（本机不用装 Hugo）

```powershell
cd "C:\Users\PC\Desktop\创作\biaohong471.github.io"

# 1) 新建一篇文章（默认用封面 images/cover-library.jpg）
.\new-post.ps1 -Title "迷雾森林的邮递员"

# 2) 用记事本 / VS Code 打开 content\posts\ 下新生成的文件，写正文、改 summary

# 3) 写完后发布（自动 git add / commit / push，1~2 分钟后上线）
.\new-post.ps1 -Publish
```

常用参数：

- `-Title "标题"` 必填；`-Slug "fog-forest-postman"` 自定义文件名和网址（不填则按日期时间命名）
- `-Summary "首页预告"`、`-Category "童话故事"`、`-Tags "童话","短篇"`
- `-Cover "images/cover-mushroom.jpg"` 指定封面（写 `-Cover ""` 则不要封面）、`-Caption "封面小字"`
- 新建时直接加 `-Publish` 可以一步生成并推送；之后再修改文章，同样用 `.\new-post.ps1 -Publish` 提交
- 如果 PowerShell 提示「在此系统上禁止运行脚本」，先执行一次：`Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

**想换新封面图**：把 1600×900 的 JPG 放进 `static/images/`，然后 `-Cover "images/你的文件名.jpg"` 即可；也可以直接复用现有的 6 张：`cover-library`、`cover-mushroom`、`cover-whale`、`cover-dragon`、`cover-guide`、`cover-bookshelf`。

### 手动方式（装了 Hugo 也可以用官方模板）

1. 在本目录打开 PowerShell，用模板生成文章：

   ```powershell
   hugo new content posts/my-new-fairytale.md
   ```

2. 用任意编辑器（VS Code / Notepad++ 等）打开生成的文件，把开头 `draft: true` 改成 `draft: false`，改好标题、摘要、标签、封面，写正文。
3. 想先在本地看看效果，可以安装 Hugo（≥ 0.158.0 的 extended 版）：

   ```powershell
   winget install --id Hugo.Hugo.Extended -e
   ```

   然后运行 `hugo server -D`，浏览器打开 http://localhost:1313 边写边看。
4. 满意后发布：

   ```powershell
   git add .
   git commit -m "新文章：迷雾森林的邮递员"
   git push
   ```

   1～2 分钟后 GitHub Actions 自动重新构建，刷新线上页面就能看到。

**封面图建议**：放到 `static/images/` 目录下，尺寸用 1600×900（16:9）的 JPG；然后文章头部这样引用：

```yaml
cover:
    image: "images/cover-mushroom.jpg"
    alt: "封面图描述"
    caption: "封面底下的小字"
```

### Markdown 小抄（本站已定好样式）

- 二级标题 `## 一、xxx`、三级标题 `### xxx` 会自动进目录，并带 ✦ 装饰
- 引用 `> 一句话` 会变成带 ❝ 的金边引用框
- 表格、有序/无序列表、行内 `代码`、三个反引号代码块（带一键复制按钮）、`---` 分隔线（变成 ✦ ✦ ✦）都有专门样式

---

## 四、改成你自己的样子

| 想改什么 | 改哪里 |
| --- | --- |
| 站点名 / 简介 / 作者 | `hugo.toml` 的 `title`、`description`、`author` |
| 顶栏站名与徽章 | `hugo.toml` 的 `[params.label]`（`text`、`icon = "images/logo.png"`） |
| 首页欢迎卡标题与文案 | `hugo.toml` 的 `[params.homeInfoParams]` |
| 导航菜单 | `hugo.toml` 的 `[[menus.main]]`（增删条目、改名称、调 `weight` 顺序） |
| 关于页内容 | `content/about.md` |
| 页脚小字 | `hugo.toml` 的 `[params.footer] text` |
| 配色、圆角、字体、星空以外的样式 | `assets/css/extended/fantasy.css` 顶部变量（`--accent` 流金色、`--title-gradient` 标题渐变、`--card-bg` 卡片底色等） |
| 星空数量、流星频率、水母与飞碟频率 | `layouts/_partials/extend_footer.html` 里的 `count`、`Math.random() < 0.0035`、`nextJellyAt` / `nextUfoAt`（水母同屏上限是 `maxJ`，手机 1 只、中屏 2 只、宽屏 3 只） |
| 示例文章 | 直接删除 `content/posts/` 里不需要的 `.md` 文件即可（封面图可一并删） |
| 社交图标 | `hugo.toml` 的 `[[params.socialIcons]]`（可用的 `name`：`github`、`rss`、`email`、`bilibili`、`zhihu`、`x` 等） |

---

## 五、开启评论（giscus，免费无广告）

评论区默认关闭显示（`hugo.toml` 里 `repoId` / `categoryId` 为空时不会输出任何内容），开启只要三步：

1. 仓库 **Settings → General → Features** 勾选 **Discussions**；进入 Discussions 标签页确认已有一个叫 `Announcements` 的分类（没有就新建一个同名分类）。
2. 打开 https://giscus.app ，在 Repository 填 `biaohong471/biaohong471.github.io`，Page ↔ Discussions mapping 选 `pathname`，Discussion category 选 `Announcements`，页面会生成一段配置代码。
3. 把代码里的 `data-repo-id` 和 `data-category-id` 两个值，分别填到 `hugo.toml` 的 `[params.giscus]` → `repoId`、`categoryId`，推送即可。评论区会自动适配深/浅色主题。

---

## 六、绑定自己的域名（可选）

1. `hugo.toml` 第一行 `baseURL` 改成 `https://你的域名/`。
2. 在域名服务商处添加解析：类型 `CNAME`，主机记录 `@`（或 `www`），记录值 `biaohong471.github.io`。
3. 仓库 **Settings → Pages → Custom domain** 填你的域名并保存，等 DNS 检查通过后勾选 **Enforce HTTPS**。
4. 用 Cloudflare 托管 DNS 无需备案；使用国内 CDN 需要备案。

---

## 七、背景纯音乐（星夜留声机）

- 首页和文章页左下角会出现「星夜留声机」播放器，曲目放在 `static/audio/`，播放器代码在 `layouts/_partials/extend_footer.html`，样式在 `assets/css/extended/music.css`。
- 四首曲目均为 Kevin MacLeod（incompetech.com）的纯音乐，按 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 授权使用：Gymnopédie No.1、Evening Fall (Piano)、Enchanted Valley、Dreamy Flashback。页面曲目列表底部已保留署名，若要继续使用请勿删除署名。
- 浏览器不允许网页未经互动就自动出声：首次访问需点击页面任意处（或直接点唱片按钮）才会开始播放；之后翻页会记住曲目和进度自动续播。点唱片暂停后，下次打开不会自动播放。想换曲目，把 MP3 放进 `static/audio/`，再改 `extend_footer.html` 里的 `TRACKS` 数组即可。

---

## 八、常见问题

- **Actions 构建失败？** 打开 Actions → 点进失败的那次运行看日志。最常见的是 `HUGO_VERSION` 与配置不兼容：工作流和本地 Hugo 都用 0.173.0 即可。
- **字体好像没生效？** 霞鹜文楷通过 jsDelivr CDN 加载，国内偶有波动；加载失败会自动回退到系统宋体/楷体，不影响阅读。想彻底本地化，可把字体文件下载到 `static/fonts/` 并改写 `extend_head.html` 里的引用。
- **部署成功但页面 404？** 确认仓库 Settings → Pages → Source 选择的是 **GitHub Actions**，且推送到了 `main` 分支。
- **想升级主题？** `themes/PaperMod/` 是直接拷贝进来的普通文件（不是 submodule），重新下载新版覆盖同名目录后推送即可。
- **giscus 评论区没出现？** 检查 `hugo.toml` 里 `repoId`、`categoryId` 是否都已填写，以及仓库是否已开启 Discussions。
- **本地命令报 `hugo` 找不到？** 安装后重开一个 PowerShell 窗口让环境变量生效。

---

*愿每一颗星，都记得你的名字 ✨*