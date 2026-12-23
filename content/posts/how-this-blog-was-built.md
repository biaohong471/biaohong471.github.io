---
title: "在星屑里搭一座小屋：本站诞生记"
date: 2026-12-23
draft: false
summary: "从零搭起星屑童话馆的全过程：为什么选 Hugo + GitHub Pages，小屋的三层结构，以及写一篇新文章有多简单。"
description: "本站建站手记与技术清单，附新文章发布流程与 Markdown 排版演示。"
tags: ["建站", "Hugo", "GitHub Pages", "博客", "Markdown"]
categories: ["魔法手记"]
cover:
    image: "images/cover-guide.jpg"
    alt: "夜晚的木桌上摊开一本魔法书，书页上方漂浮着发光的卷轴、羽毛笔、齿轮与星星"
    caption: "魔法书桌：写下一行字，它就自己长出网页"
    responsiveImages: false
ShowToc: true
TocOpen: false
ShowReadingTime: true
ShowWordCount: true
---

有人问，搭一个自己的博客到底要花多久？

我的答案是：**一个下午**。剩下的时间，都用来往里面搬星星。

## 为什么是 GitHub Pages

理由很朴素：

- **不花钱**。仓库公开就免费托管，自带 `https://biaohong471.github.io` 域名；
- **不用养服务器**。没有续费、没有备案流程、不怕忘记续证书；
- **每篇文章都是纯文本**。Markdown 存在 Git 里，换电脑、换平台都不丢；
- **自动发布**。每次 `git push` 之后，GitHub Actions 自动把网站重新构建一遍。

代价也有：`github.io` 在国内偶尔会慢。想更稳，可以绑定一个自己的域名并套上 Cloudflare。

## 这座小屋的骨架

| 部件 | 选用的魔法材料 | 负责什么 |
| --- | --- | --- |
| 网站引擎 | Hugo 0.173.0（extended） | 把 Markdown 在几百毫秒内编译成静态网页 |
| 主题底子 | PaperMod | 列表、目录、搜索、深浅色切换这些基础家具 |
| 奇幻皮肤 | 自定义 `fantasy.css` + Canvas 星空脚本 | 深夜星蓝紫配色、流金标题、卡片、流星与阅读星轨 |
| 部署 | GitHub Actions → GitHub Pages | 推送即上线 |
| 字体 | 霞鹜文楷屏幕阅读版（CDN 加载） | 带一点手写感的中文正文，加载失败自动回退系统字体 |
| 评论 | giscus（按需开启） | 基于 GitHub Discussions 的免费评论区 |

## 写一篇新文章只要一步

在项目根目录打开终端，运行：

```powershell
# 用模板生成一篇文章（自动带上日期和封面占位）
hugo new content posts/my-new-fairytale.md
```

然后编辑生成的文件，把 `draft: true` 改成 `false`，填上正文即可。文章头部大概长这样：

```yaml
---
title: "迷雾森林的邮递员"
date: 2026-12-24
draft: false
summary: "一句话预告，会显示在首页卡片上"
tags: ["童话", "短篇"]
categories: ["童话故事"]
cover:
    image: "images/cover-mushroom.jpg"
    alt: "封面图说明"
    caption: "封面底下的小字"
---
```

本地预览：

```powershell
hugo server -D
# 浏览器打开 http://localhost:1313 边写边看
```

满意了就发布：

```powershell
git add .
git commit -m "新童话：迷雾森林的邮递员"
git push
```

大约一两分钟后，文章会自己出现在 `biaohong471.github.io` 上。

## 小屋里的魔法清单

- 🔍 **站内搜索**：首页的 `index.json` 提供全文索引，搜索页输入关键词即可；
- 📑 **文章目录**：长文自动在开头生成可折叠目录（由小标题驱动）；
- 🌌 **星空背景**：Canvas 实时绘制的闪烁星星，偶尔还有流星划过；
- 🪄 **阅读星轨**：进入文章页后，屏幕顶端会出现一条随滚动前进的渐变光带；
- 🌗 **双主题**：右上角月亮按钮在「夜幻」深色与「晨曦」浅色之间切换，选择会记在浏览器里；
- 📋 **代码一键复制**：鼠标移到代码块上，右上角出现「复制」按钮；
- 🖼️ **封面图与卡片**：每篇文章都有一张 16:9 封面，首页列表直接展示；
- 🏷️ **分类 + 标签**：两套维度交叉索引，另有按年月排好的归档页；
- 💬 **评论区**：giscus 填好 ID 后自动出现在文章底部（现在故意留空，等你去填）。

## 一点小心得

> 内容才是魔法，主题只是那间装魔法的屋子。

- 先把**第一篇**写出来，再去折腾主题。不然很容易花一整晚调边距，却一个字没写；
- 封面图统一 16:9（本站用 1600×900 的 JPG），文章看起来会整齐很多；
- 标题不必中规中矩，但摘要一定写——它决定了读者在首页会不会点进来；
- 字体、动效都是锦上添花，关了它们，文章也应该照样好读。

---

*下一步：把这间屋子的钥匙交给未来的自己。*