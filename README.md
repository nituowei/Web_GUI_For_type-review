# Web GUI For type-review

One-click Ubuntu deployment wrapper for [xiaolai/type-review](https://github.com/xiaolai/type-review), a clean adaptive typing-practice web app.

[中文说明](#中文说明)

## Features

- One-command deployment for Ubuntu 24.04 x86_64 public cloud servers.
- Installs system dependencies, Node.js 22, pnpm, Nginx, Git, rsync, and UFW if needed.
- Clones and builds the upstream `xiaolai/type-review` project from source.
- Serves the production `dist/` directory with Nginx.
- Runs in the background through `systemd` managed `nginx.service`.
- Keeps serving after SSH or terminal exits.
- Starts automatically after server reboot.
- Defaults to port `8080`, with `PORT=xxxx` override support.
- Checks local UFW status and opens the selected TCP port when UFW is active.
- Uses hash routing and static-file hosting, so no Node.js app server needs to stay alive.

## What Is type-review?

`type-review` is a browser-based typing-practice app with adaptive drills, benchmark mode, custom text uploads, keyboard/finger stats, themes, and local-only storage.

The original project is a SolidJS + TypeScript + Vite single-page app. User data is stored in the browser's IndexedDB. No account, no backend database, and no telemetry are required for normal use.

## Requirements

- Ubuntu 24.04 x86_64
- A public cloud server with outbound internet access
- A public IP address
- `sudo` or root access
- Cloud provider security group allowing your chosen TCP port, default `8080`

The script handles server-side package installation. Your cloud provider firewall/security group is outside the server, so you may still need to open TCP `8080` in the provider console.

## One-Click Deployment

```bash
git clone https://github.com/nituowei/Web_GUI_For_type-review.git
cd Web_GUI_For_type-review
sudo bash deploy-type-review.sh
```

Then open:

```text
http://YOUR_PUBLIC_IP:8080
```

## Custom Port

```bash
sudo PORT=80 bash deploy-type-review.sh
```

or:

```bash
sudo PORT=3000 bash deploy-type-review.sh
```

The script writes the matching Nginx config and opens that port in UFW when UFW is active.

## Background Running

This deployment does not use `pnpm dev`, `pnpm preview`, `nohup`, `tmux`, `screen`, or PM2.

The app is built into static files and served by Nginx:

```text
source repo -> pnpm build -> dist/ -> /var/www/type-review -> nginx.service
```

After installation, Nginx is enabled and restarted:

```bash
systemctl enable nginx
systemctl restart nginx
```

So the Web UI will keep running after the terminal closes and will come back automatically after reboot.

## Useful Commands

Check service status:

```bash
systemctl status nginx
```

Restart the Web UI service:

```bash
sudo systemctl restart nginx
```

View Nginx logs:

```bash
sudo journalctl -u nginx -n 100 --no-pager
```

Redeploy the latest upstream version:

```bash
cd Web_GUI_For_type-review
sudo bash deploy-type-review.sh
```

## Customize The Practice Content

There are two levels of customization:

- Per-user custom text: open the deployed site, go to the library page, paste text or upload `.txt` / `.md`. The content stays in that browser's IndexedDB.
- Built-in site content: fork or modify `xiaolai/type-review`, edit its bundled corpus JSON files, then run this deployment script with a custom `REPO_URL`.

Example:

```bash
sudo REPO_URL=https://github.com/YOUR_NAME/type-review.git BRANCH=main bash deploy-type-review.sh
```

Useful upstream files:

- `src/io/corpus/data/quotes.json`
- `src/io/corpus/data/code/*.json`

## Design Notes

- This repo is only a deployment wrapper. The application source remains upstream at `xiaolai/type-review`.
- Static hosting is preferred because the app does not need a long-running Node.js process.
- Nginx is simpler and more durable on a public Ubuntu server than keeping a Vite preview process alive.
- `/api/stats` from the original Cloudflare Pages deployment is not required for typing practice. On a self-hosted Nginx deployment, the public site-stats page may show that the endpoint is unavailable.
- If the public URL does not open but `curl http://127.0.0.1:8080` works on the server, check your cloud provider security group first.

## 中文说明

一个给 [xiaolai/type-review](https://github.com/xiaolai/type-review) 准备的 Ubuntu 公有云一键部署脚本。

重点是：**一条命令安装依赖、拉取源码、构建前端、配置 Nginx、放行本机防火墙端口，并让服务在后台长期运行。**

## 功能

- 面向 Ubuntu 24.04 x86_64 公有云主机。
- 自动安装系统依赖、Node.js 22、pnpm、Nginx、Git、rsync、UFW。
- 自动克隆并构建上游 `xiaolai/type-review`。
- 使用 Nginx 托管生产环境静态文件。
- 默认端口 `8080`，也可以通过 `PORT=xxxx` 自定义。
- Nginx 由 `systemd` 管理，终端退出、SSH 断开都不会停。
- 服务器重启后自动恢复服务。
- 检查 UFW 状态；如果 UFW 已启用，会自动放行对应 TCP 端口。

## 系统要求

- Ubuntu 24.04 x86_64
- 公有云主机，有公网 IP
- 机器可以自由访问互联网
- 有 `sudo` 或 root 权限
- 云厂商安全组需要放行你的端口，默认是 TCP `8080`

注意：脚本只能检查服务器内部的 UFW。云厂商控制台里的安全组/防火墙，需要你在云平台里放行。

## 一键部署

```bash
git clone https://github.com/nituowei/Web_GUI_For_type-review.git
cd Web_GUI_For_type-review
sudo bash deploy-type-review.sh
```

打开：

```text
http://你的公网IP:8080
```

## 自定义端口

```bash
sudo PORT=80 bash deploy-type-review.sh
```

或者：

```bash
sudo PORT=3000 bash deploy-type-review.sh
```

## 为什么不会因为终端退出而停止？

脚本不是启动一个前台的 `pnpm dev` 或 `pnpm preview`。

它会先构建静态文件，然后交给 Nginx：

```text
源码 -> pnpm build -> dist/ -> /var/www/type-review -> nginx.service
```

脚本最后会执行：

```bash
systemctl enable nginx
systemctl restart nginx
```

所以服务由系统后台管理，不受当前 terminal 或 SSH 会话影响。

## 常用命令

查看状态：

```bash
systemctl status nginx
```

重启服务：

```bash
sudo systemctl restart nginx
```

查看日志：

```bash
sudo journalctl -u nginx -n 100 --no-pager
```

重新部署最新版：

```bash
cd Web_GUI_For_type-review
sudo bash deploy-type-review.sh
```

## 自定义打字练习内容

有两种方式：

- 普通用户自定义：进入网页里的 library 页面，粘贴文本或上传 `.txt` / `.md`。内容保存在当前浏览器 IndexedDB，不会上传服务器。
- 站点内置内容：fork 或修改 `xiaolai/type-review`，编辑内置 corpus JSON，再用本脚本部署你的 fork。

示例：

```bash
sudo REPO_URL=https://github.com/YOUR_NAME/type-review.git BRANCH=main bash deploy-type-review.sh
```

上游内置内容主要在：

- `src/io/corpus/data/quotes.json`
- `src/io/corpus/data/code/*.json`

## 设计建议

- 这个仓库只负责部署包装，不复制上游应用源码。
- type-review 是静态前端应用，最适合用 Nginx 托管。
- 用 Nginx 比长期挂一个 Node/Vite 进程更稳，也更符合公有云服务器习惯。
- 如果服务器本机访问正常，但公网打不开，优先检查云厂商安全组是否放行 TCP `8080`。
