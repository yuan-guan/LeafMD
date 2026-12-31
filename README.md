<p align="center">
  <img src="docs/leafmd.png" width="96" alt="LeafMD">
</p>

<h1 align="center">LeafMD</h1>

<p align="center">
  <strong>不占底部程序坞（Dock） · 不占顶部菜单栏 · 关掉最后一个窗口就退出</strong>
</p>
<p align="center">
  A macOS Markdown reader with no Dock icon, no menu bar icon, and no background process after you close the last window.
</p>

LeafMD 是一款只读的 macOS Markdown 阅读器。把它设为默认应用后，在 Finder 里双击 `.md` 文件就能看。读完按 `⌘W` 关掉窗口，只有一份文档时，应用也随之退出。

**阅读时，屏幕上只有文档窗口。** LeafMD 不会在程序坞里多放一个图标，也不会在菜单栏右侧添加常驻按钮。它不注册登录项，不需要后台服务。要再看一份文件，直接双击即可。

## 从源码安装

需要 macOS 14 或更高版本及 Xcode Command Line Tools。若尚未安装开发工具，先运行 `xcode-select --install`。构建使用系统自带的 Swift、AppKit、WebKit 和 cmark-gfm，无需下载第三方依赖。

```bash
git clone https://github.com/yuan-guan/LeafMD.git
cd LeafMD
./build.sh
open -R .build/LeafMD.app
```

Finder 会选中构建好的 `LeafMD.app`。把它拖到「应用程序」文件夹。脚本只在本机签名和验证应用，不会更改默认打开方式。

### 让双击直接打开 Markdown

1. 在 Finder 中选中一个 `.md` 文件，按 `⌘I` 打开「显示简介」。
2. 展开「打开方式」，选择刚安装的 **LeafMD**。
3. 点击「全部更改」，确认后再双击文件试试。

<img src="docs/markdown.png" width="48" alt="白色折角纸张上的绿色叶子" align="left">

设为默认应用后，Markdown 文件会使用 LeafMD 的绿叶文档图标。开启 Finder 图标预览后，部分文件可能显示内容缩略图。

**从 1.0 升级**　1.0.1 使用新的应用标识。请用新版替换旧版，并按上面的步骤重新选择一次默认应用。若图标仍未更新，请先在「显示简介」里确认打开方式，再重新登录 macOS。

## 阅读体验

- 跟随系统切换浅色和深色外观，支持表格、任务列表、删除线、引用和代码块。
- 在编辑器中保存文件后，阅读窗口会自动刷新，并尽量保留滚动位置。
- 同一文件重复打开时会复用窗口。不同文件各有独立窗口，关闭其中一个不影响其他文档。
- 支持 `.md`、`.markdown`、`.mdown` 和 `.mkd`，单个文件上限为 20 MiB，推荐使用 UTF-8。

| 操作 | 快捷键 |
| --- | --- |
| 打开其他文档 | `⌘O` |
| 查找、关闭查找框 | `⌘F`、`Esc` |
| 下一处、上一处 | `⌘G`、`⇧⌘G` |
| 放大、缩小、还原 | `⌘+`、`⌘−`、`⌘0` |
| 重新读取文件 | `⌘R` |
| 关闭窗口、退出应用 | `⌘W`、`⌘Q` |

## 本地内容和外部链接

文档在本机解析。LeafMD 不执行文档中的脚本，不渲染原始 HTML，也不自动下载远程图片。可以显示文档所在目录及子目录中的 PNG、JPEG、GIF、WebP、AVIF 和 HEIC 图片，单张上限为 32 MiB。主动点击网页链接时，会调用系统默认浏览器。

## 构建与测试

```bash
./build.sh test
```

在已登录桌面的 Mac 上运行。测试会短暂打开独立的测试应用，使用临时文档检查程序坞隐藏、窗口复用、中文和表格渲染、本地图片、脚本过滤、保存后刷新及关闭最后一个窗口时退出。测试不会改变文件关联。

控制应用显示方式的是 [Info.plist](Resources/Info.plist) 中的 `LSUIElement` 和 [应用入口](Sources/main.swift) 中的 `.accessory`。应用没有创建菜单栏状态项。窗口管理和文件监听见 [Reader.swift](Sources/Reader.swift)。

## 许可证

[MIT](LICENSE) · [yuan-guan](https://github.com/yuan-guan)
