#requires -Version 5.1
<#
.SYNOPSIS
    在「星屑童话馆」里快速新建一篇奇幻童话文章。

.DESCRIPTION
    在 content/posts/ 下生成一个已经写好头部信息（标题、日期、封面、标签等）的 Markdown 文件，
    不需要本机安装 Hugo。加 -Publish 会顺便 git add / commit / push，GitHub Actions 自动上线。

.EXAMPLE
    .\new-post.ps1 -Title "迷雾森林的邮递员"
    生成一篇文章，封面默认用 images/cover-library.jpg。

.EXAMPLE
    .\new-post.ps1 -Title "迷雾森林的邮递员" -Slug "fog-forest-postman" -Cover "images/cover-mushroom.jpg" -Category "童话故事" -Tags "童话","短篇","森林" -Summary "一句话预告，会显示在首页卡片上" -Caption "封面底下的小字"

.EXAMPLE
    .\new-post.ps1 -Publish
    不新建文件，只把当前已改好的文章提交并推送到 GitHub（发布）。

.EXAMPLE
    .\new-post.ps1 -Title "无封面的小故事" -Cover ""
    不设置封面图。
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Title,

    [string]$Slug,

    [string]$Summary = "一句话预告，会显示在首页卡片上",

    [string]$Category = "童话故事",

    [string[]]$Tags = @("童话"),

    [string]$Cover = "images/cover-library.jpg",

    [string]$Alt = "",

    [string]$Caption = "",

    [switch]$Publish
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$postsDir = Join-Path $root "content\posts"

function ConvertTo-YamlText([string]$value) {
    if ($null -eq $value) { return "" }
    return ($value -replace '\\', '\\' -replace '"', '\"')
}

function Invoke-GitPublish {
    Push-Location $root
    try {
        $status = git status --porcelain
        if (-not $status) {
            Write-Host "没有需要提交的改动。" -ForegroundColor Yellow
            return
        }
        git add -A
        $msg = if ($Title) { "新文章：$Title" } else { "更新文章" }
        git commit -m $msg | Out-Null
        git push origin main
        if ($LASTEXITCODE -eq 0) {
            Write-Host ""
            Write-Host "已推送到 GitHub！约 1~2 分钟后访问 https://biaohong471.github.io 查看。" -ForegroundColor Green
            Write-Host "可在仓库 Actions 页看到 Deploy Hugo site to Pages 变成绿色对勾。" -ForegroundColor Green
        } else {
            Write-Warning "git push 失败，请检查网络或 GitHub 登录状态后重试。"
        }
    } finally {
        Pop-Location
    }
}

# 只发布：不新建文件，直接提交并推送现有改动
if ($Publish -and -not $Title) {
    Invoke-GitPublish
    return
}

if (-not $Title) {
    Write-Host "请提供文章标题，例如：" -ForegroundColor Yellow
    Write-Host '  .\new-post.ps1 -Title "迷雾森林的邮递员"' -ForegroundColor Cyan
    Write-Host '  .\new-post.ps1 -Title "迷雾森林的邮递员" -Publish' -ForegroundColor Cyan
    return
}

if (-not (Test-Path -LiteralPath $postsDir)) {
    throw "找不到文章目录：$postsDir（请在博客工程目录里运行本脚本）"
}

if (-not $Slug) {
    $Slug = "post-" + (Get-Date -Format "yyyyMMdd-HHmm")
}
$Slug = ($Slug.Trim() -replace '\s+', '-')

$filePath = Join-Path $postsDir ($Slug + ".md")
if (Test-Path -LiteralPath $filePath) {
    throw "文件已存在：$filePath`n请换一个 -Slug，例如：.\new-post.ps1 -Title `"$Title`" -Slug `"$Slug-2`""
}

# 兼容 `-Tags 童话,短篇` 被整体传成一个字符串的情况
$Tags = @($Tags | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().Trim('"', "'") } | Where-Object { $_ })
if ($Tags.Count -eq 0) { $Tags = @("童话") }

$date = (Get-Date).ToString("yyyy-MM-dd")
$tagsYaml = ($Tags | ForEach-Object { '"' + (ConvertTo-YamlText $_) + '"' }) -join ", "
$altText = if ($Alt) { $Alt } else { "$Title 的封面图" }

$coverBlock = ""
if ($Cover) {
    $coverBlock = @"
cover:
    image: "$(ConvertTo-YamlText $Cover)"
    alt: "$(ConvertTo-YamlText $altText)"
    caption: "$(ConvertTo-YamlText $Caption)"
    responsiveImages: false
"@
}

$content = @"
---
title: "$(ConvertTo-YamlText $Title)"
date: $date
draft: false
summary: "$(ConvertTo-YamlText $Summary)"
description: ""
tags: [$tagsYaml]
categories: ["$(ConvertTo-YamlText $Category)"]
$coverBlock
ShowToc: true
TocOpen: false
ShowReadingTime: true
ShowWordCount: true
---

在这里开始写正文吧。第一段可以直接写故事的开头——

> 小提示：这句话只是示范引用框效果，写完正文后把这一段删掉。

## 第一小节

正文内容……（`##` 开头的标题会自动进入文章目录）

## 第二小节

正文内容……

---

*祝写作愉快 ✨*
"@

# 用 UTF-8（无 BOM）写入，确保 Hugo 和 GitHub 都能正确解析中文
[System.IO.File]::WriteAllText($filePath, $content, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "已创建文章：$filePath" -ForegroundColor Green
Write-Host "用记事本 / VS Code 打开它，把正文和 summary 改成你自己的内容即可。"
Write-Host ""
Write-Host "写完后发布（任选一种）：" -ForegroundColor Cyan
Write-Host "  1) .\new-post.ps1 -Publish"
Write-Host "  2) git add . ; git commit -m `"新文章：$Title`" ; git push"
Write-Host ""
Write-Host "封面图说明：把 1600x900 的 JPG 放进 static\images\ 后，用 -Cover `"images\你的图.jpg`" 指定；" -ForegroundColor DarkGray
Write-Host "也可以直接复用现有封面：cover-library / cover-mushroom / cover-whale / cover-dragon / cover-guide / cover-bookshelf。" -ForegroundColor DarkGray

if ($Publish) {
    Invoke-GitPublish
}