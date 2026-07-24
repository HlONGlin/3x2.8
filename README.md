# 3x-ui v2.8.11 中文一键安装脚本

用于在 Linux 服务器上一键安装、回退/覆盖安装、卸载和查看 `3x-ui v2.8.11` 面板信息的中文管理脚本。

脚本文件：`install-3xui-2.8.11-cn.sh`

项目地址：<https://github.com/HlONGlin/3x2.8>

## 功能说明

- 安装 `3x-ui v2.8.11`
- 从其他版本回退或覆盖安装到 `v2.8.11`
- 卸载 `3x-ui`
- 显示面板链接、账号和密码
- 安装、回退、卸载前自动备份现有文件

## 系统要求

- Linux 系统
- root 权限
- 已安装 `curl` 和 `tar`
- 支持的 CPU 架构：`amd64`、`386`、`arm64`、`armv7`、`armv6`、`armv5`、`s390x`

## 一键运行

使用 `root` 用户执行：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/HlONGlin/3x2.8/main/install-3xui-2.8.11-cn.sh)
```

如果当前不是 `root` 用户，可使用：

```bash
sudo bash -c "$(curl -Ls https://raw.githubusercontent.com/HlONGlin/3x2.8/main/install-3xui-2.8.11-cn.sh)"
```

运行后按菜单提示选择：

```text
1. 安装 3x-ui v2.8.11
2. 回退/覆盖安装到 v2.8.11
3. 卸载 3x-ui
4. 显示面板链接、账号和密码
0. 退出
```

## 下载后运行

也可以先下载脚本，再手动执行：

```bash
curl -LO https://raw.githubusercontent.com/HlONGlin/3x2.8/main/install-3xui-2.8.11-cn.sh
chmod +x install-3xui-2.8.11-cn.sh
sudo ./install-3xui-2.8.11-cn.sh
```

## 安装完成后

脚本会自动显示面板信息：

```text
版本：v2.8.11
链接：http://服务器IP:端口/路径
账号：面板账号
密码：面板密码
管理命令：x-ui
```

如需再次查看或管理面板，可在服务器执行：

```bash
x-ui
```

## 备份说明

脚本在安装、回退/覆盖安装、卸载前会自动备份现有文件，备份目录为：

```text
/root/3x-ui-backups
```

可能备份的内容包括：

- `/etc/x-ui`
- `/usr/local/x-ui`
- `/usr/bin/x-ui`

## 注意事项

- 请在自己的服务器上确认脚本内容后再执行。
- 安装过程中会调用 3x-ui 官方安装脚本并指定版本 `v2.8.11`。
- 如果服务器无法访问 GitHub，脚本下载可能失败。
- 卸载时默认保留 `/etc/x-ui` 配置和数据库；只有确认输入 `y` 时才会删除。
