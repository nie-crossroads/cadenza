# Cadenza

独立于博客的音乐平台。登录后搜索歌曲、试听，并把选中的歌转存到对象存储，再写入博客已有的 `blog_music`。博客后台继续只管理已经入库的音乐。

页面标题是 Cadenza，角落留一行 Crossroads。

## 技术栈

- 服务：Go，HTTP 用标准库 `net/http`。
- 页面：Vue 3 + Vite + TypeScript + `vue-router`。样式写在单文件组件里，图标用内联 SVG。
- 对象存储：腾讯云 COS（`github.com/tencentyun/cos-go-sdk-v5`）。
- MCP：官方 Go SDK，只用于本机 stdio，子命令 `cadenza mcp`。

Node 只在开发机跑 Vite 和打包。上线时 Vue 产物用 `go:embed` 嵌进 Go 程序，服务器只跑这一个进程。

## 目录

```text
cadenza/
  cadenza.md          实现说明，技术选型以本文为准
  cmd/cadenza/        程序入口（网页、REST、音频转发、mcp 子命令）
  internal/music/     搜索、试听、转存、写入博客
  web/                Vue 3 页面
  design/             页面设计稿
```

`cmd` 是入口，`internal/music` 是核心，`web` 是页面。搜索和入库的逻辑只写在核心里。网页、REST、MCP 调用同一套核心。

## 当前进度

`web/` 有登录页和主页。Go 进程同时提供页面、REST 和 `cadenza mcp`。搜索、试听转发、音质选择和入库都在 `internal/music`。来源有网易、ＱＱ、酷狗、酷我、千千、一听、咪咕。浏览器只访问本机的转发地址。试听固定标准音质；添加时先选音质，确认这一档能播后再下载上传。

歌词、gRPC、App 不在第一版范围内。

### 还没完成

代码已经写好，但环境没填，真实添加还没跑通过：

- 对象存储：`.env` 里桶、密钥、域名是空的。未配置时不会上传，确认添加会失败。
- 写入博客：`CADENZA_BLOG_URL` 和 `CADENZA_BLOG_TOKEN` 是空的。还没有和博客 `BlogService` 成功写入过一首。
- REST 和 MCP 的访问令牌是空的。这两扇门现在不能添加。网页添加走登录口令。

七个来源里，有五个还不能稳定试听和转存：

- 网易、酷我可以拿到音频。
- ＱＱ、酷狗、千千、一听、咪咕多数时候没有可播放地址。搜索能出列表，试听和添加会在检查或下载时失败。
- 网易登录 Cookie（`CADENZA_SOURCE_KEY`）没配。会员才能听的高品和 Hi-Res 会拿不到。

## 本地开发

页面：

```bash
cd web
npm install
npm run dev
```

接口：

```bash
go run ./cmd/cadenza
```

默认监听 `:8080`。Vite 把 `/api` 代理到这里。环境变量见 `.env.example`，复制为 `.env` 后填写，不要提交。没有对象存储和博客配置时，搜索和试听仍可启动；添加需要这两项。

网页添加使用登录后的 HttpOnly Cookie。REST 添加使用请求头 `Authorization: Bearer <访问令牌>`，路径同样是 `POST /api/music`。本机 Agent 用 `cadenza mcp`，令牌只放在环境变量里。

没有 Go 进程时，页面可以离线演示：

```bash
# PowerShell
$env:VITE_API_MODE = "mock"
npm run dev
```

类型检查与打包：

```bash
npm run typecheck
npm run build
```

把页面嵌进同一个进程时，先打包再编译：

```bash
cd web
npm run build
cd ..
go build -o cadenza.exe ./cmd/cadenza
```

## 行为摘要

1. 搜索只返回曲目信息：歌名、歌手、封面、时长、来源、来源侧 id。播放地址不交给浏览器，也不写入博客。
2. 试听由 Go 向源站取音频再转给浏览器，转发支持 `Range`。
3. 添加时 Go 下载音频，上传到现有 COS，再调用博客添加接口。不上传封面，也不传封面字段。按歌名加作者查重，已有则提示。
4. Cadenza 不连接博客数据库，只调用博客已有的添加接口。

凭证放在环境变量里，页面不出现 COS 密钥、博客令牌和音乐源密钥。网页登录后使用 Cookie；REST 和 MCP 共用访问令牌。

完整约束见 [cadenza.md](cadenza.md)。给后续实现用的约定见 [AGENTS.md](AGENTS.md)。
