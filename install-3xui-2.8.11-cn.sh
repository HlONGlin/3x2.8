#!/usr/bin/env bash

set -u

TARGET_VERSION="v2.8.11"
INSTALL_URL="https://raw.githubusercontent.com/MHSanaei/3x-ui/master/install.sh"
BACKUP_ROOT="/root/3x-ui-backups"
XUI_DIR="/usr/local/x-ui"
XUI_BIN="/usr/bin/x-ui"

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
blue='\033[0;34m'
plain='\033[0m'

info() { echo -e "${green}$*${plain}"; }
warn() { echo -e "${yellow}$*${plain}"; }
error() { echo -e "${red}$*${plain}"; }

pause() {
    echo
    read -rp "按回车键返回主菜单..." _
}

check_root() {
    if [[ "${EUID}" -ne 0 ]]; then
        error "错误：请使用 root 权限运行此脚本。"
        echo "示例：sudo bash $0"
        exit 1
    fi
}

check_linux() {
    if [[ "$(uname -s 2>/dev/null)" != "Linux" ]]; then
        error "错误：此脚本仅支持 Linux 系统。"
        exit 1
    fi
}

need_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        error "缺少必要命令：$1"
        echo "请先安装 $1 后重试。"
        exit 1
    fi
}

detect_arch() {
    case "$(uname -m)" in
        x86_64|x64|amd64) echo "amd64" ;;
        i386|i686|x86) echo "386" ;;
        armv8*|arm64|aarch64) echo "arm64" ;;
        armv7*|armv7l|armv7|armhf) echo "armv7" ;;
        armv6*|armv6l) echo "armv6" ;;
        armv5*|armv5l) echo "armv5" ;;
        s390x) echo "s390x" ;;
        *) echo "unsupported" ;;
    esac
}

show_system_info() {
    local os="未知"
    local arch

    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        os="${PRETTY_NAME:-${ID:-未知}}"
    fi

    arch="$(detect_arch)"
    echo -e "${blue}系统：${plain}${os}"
    echo -e "${blue}架构：${plain}${arch}"

    if [[ "${arch}" == "unsupported" ]]; then
        warn "当前 CPU 架构不在 3x-ui ${TARGET_VERSION} 官方 Linux 包支持列表中。"
    fi
}

backup_xui() {
    local reason="$1"
    local timestamp
    local backup_dir

    timestamp="$(date +%Y%m%d-%H%M%S)"
    backup_dir="${BACKUP_ROOT}/${reason}-${timestamp}"

    mkdir -p "${backup_dir}"

    if [[ -d /etc/x-ui ]]; then
        cp -a /etc/x-ui "${backup_dir}/etc-x-ui"
    fi
    if [[ -d "${XUI_DIR}" ]]; then
        cp -a "${XUI_DIR}" "${backup_dir}/usr-local-x-ui"
    fi
    if [[ -f "${XUI_BIN}" ]]; then
        cp -a "${XUI_BIN}" "${backup_dir}/x-ui-command"
    fi

    if find "${backup_dir}" -mindepth 1 -maxdepth 1 | grep -q .; then
        info "已创建备份：${backup_dir}"
    else
        rmdir "${backup_dir}" 2>/dev/null || true
        warn "未发现现有 3x-ui 文件，跳过备份。"
    fi
}

download_official_installer() {
    local tmp_file="$1"

    info "正在下载 3x-ui 官方安装脚本..."
    if ! curl -fL --connect-timeout 15 --retry 3 --retry-delay 3 -o "${tmp_file}" "${INSTALL_URL}"; then
        error "下载官方安装脚本失败，请检查网络或 GitHub 访问。"
        return 1
    fi

    if [[ ! -s "${tmp_file}" ]]; then
        error "下载到的安装脚本为空。"
        return 1
    fi

    chmod +x "${tmp_file}"
}

run_official_install() {
    local tmp_file
    tmp_file="$(mktemp /tmp/3x-ui-install.XXXXXX.sh)" || return 1

    if ! download_official_installer "${tmp_file}"; then
        rm -f "${tmp_file}"
        return 1
    fi

    info "开始安装 3x-ui ${TARGET_VERSION}，请按提示完成官方安装流程。"
    bash "${tmp_file}" "${TARGET_VERSION}"
    local rc=$?
    rm -f "${tmp_file}"
    return "${rc}"
}

get_public_ip() {
    local api
    for api in \
        "https://api4.ipify.org" \
        "https://ipv4.icanhazip.com" \
        "https://4.ident.me"; do
        local ip
        ip="$(curl -fsS --max-time 3 "${api}" 2>/dev/null | tr -d '[:space:]')"
        if [[ "${ip}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            echo "${ip}"
            return 0
        fi
    done
    echo "服务器IP"
}

read_setting_value() {
    local key="$1"
    if [[ -x "${XUI_DIR}/x-ui" ]]; then
        "${XUI_DIR}/x-ui" setting -show true 2>/dev/null | awk -F': ' -v k="${key}" '$1 == k {print $2; exit}' | tr -d '[:space:]'
    fi
}

show_panel_info() {
    local username=""
    local password=""
    local panel_port=""
    local web_path=""
    local access_url=""
    local scheme="http"
    local host
    local cert=""

    if [[ -r /etc/x-ui/install-result.env ]]; then
        # shellcheck disable=SC1091
        . /etc/x-ui/install-result.env
        username="${XUI_USERNAME:-}"
        password="${XUI_PASSWORD:-}"
        panel_port="${XUI_PANEL_PORT:-}"
        web_path="${XUI_WEB_BASE_PATH:-}"
        access_url="${XUI_ACCESS_URL:-}"
    fi

    username="${username:-$(read_setting_value username)}"
    password="${password:-$(read_setting_value password)}"
    panel_port="${panel_port:-$(read_setting_value port)}"
    web_path="${web_path:-$(read_setting_value webBasePath)}"
    web_path="${web_path#/}"

    if [[ -x "${XUI_DIR}/x-ui" ]]; then
        cert="$(${XUI_DIR}/x-ui setting -getCert true 2>/dev/null | awk -F': ' '$1 == "cert" {print $2; exit}' | tr -d '[:space:]')"
    fi
    if [[ -n "${cert}" ]]; then
        scheme="https"
    fi

    if [[ -z "${access_url}" ]]; then
        host="$(get_public_ip)"
        if [[ -n "${panel_port}" && -n "${web_path}" ]]; then
            access_url="${scheme}://${host}:${panel_port}/${web_path}"
        fi
    fi

    echo
    echo -e "${green}================ 3x-ui 面板信息 ================${plain}"
    echo -e "版本：${TARGET_VERSION}"
    echo -e "链接：${access_url:-未能自动获取，请执行 x-ui settings 查看}"
    echo -e "账号：${username:-未能自动获取，请执行 x-ui settings 查看}"
    echo -e "密码：${password:-未能自动获取，请执行 x-ui settings 查看}"
    echo -e "管理命令：x-ui"
    echo -e "=================================================${plain}"
    echo
}

install_target_version() {
    show_system_info
    if [[ "$(detect_arch)" == "unsupported" ]]; then
        return 1
    fi

    backup_xui "install"
    if run_official_install; then
        info "3x-ui ${TARGET_VERSION} 安装完成。"
        show_panel_info
    else
        error "安装失败。若旧版本被影响，请检查上方备份目录并手动恢复。"
        return 1
    fi
}

rollback_to_target_version() {
    show_system_info
    if [[ "$(detect_arch)" == "unsupported" ]]; then
        return 1
    fi

    warn "此操作会将当前 3x-ui 覆盖安装为 ${TARGET_VERSION}，可用于从新版本回退到老版本。"
    read -rp "确认继续回退/覆盖安装？请输入 y 确认：" confirm
    if [[ "${confirm}" != "y" && "${confirm}" != "Y" ]]; then
        warn "已取消回退。"
        return 0
    fi

    backup_xui "rollback-to-${TARGET_VERSION}"
    if run_official_install; then
        info "已回退/覆盖安装到 3x-ui ${TARGET_VERSION}。"
        show_panel_info
    else
        error "回退失败。请检查备份目录：${BACKUP_ROOT}"
        return 1
    fi
}

uninstall_xui() {
    warn "卸载会停止并删除 3x-ui 程序、服务和命令，但会先保留备份。"
    read -rp "确认卸载 3x-ui？请输入 y 确认：" confirm
    if [[ "${confirm}" != "y" && "${confirm}" != "Y" ]]; then
        warn "已取消卸载。"
        return 0
    fi

    read -rp "是否同时删除 /etc/x-ui 配置和数据库？默认不删除，输入 y 删除：" remove_config

    backup_xui "uninstall"

    systemctl stop x-ui >/dev/null 2>&1 || true
    systemctl disable x-ui >/dev/null 2>&1 || true
    rc-service x-ui stop >/dev/null 2>&1 || true
    rc-update del x-ui >/dev/null 2>&1 || true

    rm -rf "${XUI_DIR}"
    rm -f "${XUI_BIN}"
    rm -f /etc/systemd/system/x-ui.service
    rm -f /etc/init.d/x-ui
    if [[ "${remove_config}" == "y" || "${remove_config}" == "Y" ]]; then
        rm -rf /etc/x-ui
        warn "已删除 /etc/x-ui 配置和数据库。"
    else
        warn "已保留 /etc/x-ui 配置和数据库。"
    fi
    systemctl daemon-reload >/dev/null 2>&1 || true

    info "3x-ui 已卸载。备份保存在：${BACKUP_ROOT}"
}

show_menu() {
    clear 2>/dev/null || true
    echo -e "${green}========================================${plain}"
    echo -e "${green}  3x-ui ${TARGET_VERSION} 中文安装管理脚本${plain}"
    echo -e "${green}========================================${plain}"
    echo "1. 安装 3x-ui ${TARGET_VERSION}"
    echo "2. 回退/覆盖安装到 ${TARGET_VERSION}"
    echo "3. 卸载 3x-ui"
    echo "4. 显示面板链接、账号和密码"
    echo "0. 退出"
    echo -e "${green}========================================${plain}"
}

main() {
    check_linux
    check_root
    need_command curl
    need_command tar

    while true; do
        show_menu
        read -rp "请输入数字选项：" choice
        case "${choice}" in
            1) install_target_version; pause ;;
            2) rollback_to_target_version; pause ;;
            3) uninstall_xui; pause ;;
            4) show_panel_info; pause ;;
            0) exit 0 ;;
            *) warn "无效选项，请输入 1、2、3、4 或 0。"; pause ;;
        esac
    done
}

main "$@"
