#!/usr/bin/env bash
set -euo pipefail

OPEND_DIR="/opt/futu-opend"
CFG_FILE="${OPEND_CFG_FILE:-${OPEND_DIR}/FutuOpenD.xml}"

# Generate FutuOpenD.xml from environment variables unless a custom config path is provided
if [ -z "${OPEND_CFG_FILE:-}" ]; then
  {
    echo "<futu_opend>"
    echo "  <ip>${OPEND_IP:-0.0.0.0}</ip>"
    echo "  <api_port>${OPEND_API_PORT:-11111}</api_port>"
    echo "  <lang>${OPEND_LANG:-en}</lang>"
    echo "  <log_level>${OPEND_LOG_LEVEL:-info}</log_level>"

    [ -n "${OPEND_LOG_PATH:-}" ] && echo "  <log_path>${OPEND_LOG_PATH}</log_path>"

    echo "  <push_proto_type>${OPEND_PUSH_PROTO_TYPE:-0}</push_proto_type>"

    [ -n "${OPEND_QOT_PUSH_FREQUENCY:-}" ] && echo "  <qot_push_frequency>${OPEND_QOT_PUSH_FREQUENCY}</qot_push_frequency>"
    [ -n "${OPEND_TELNET_IP:-}" ] && echo "  <telnet_ip>${OPEND_TELNET_IP}</telnet_ip>"
    [ -n "${OPEND_TELNET_PORT:-}" ] && echo "  <telnet_port>${OPEND_TELNET_PORT}</telnet_port>"
    [ -n "${OPEND_RSA_PRIVATE_KEY:-}" ] && echo "  <rsa_private_key>${OPEND_RSA_PRIVATE_KEY}</rsa_private_key>"

    echo "  <price_reminder_push>${OPEND_PRICE_REMINDER_PUSH:-1}</price_reminder_push>"
    echo "  <auto_hold_quote_right>${OPEND_AUTO_HOLD_QUOTE_RIGHT:-1}</auto_hold_quote_right>"
    echo "  <future_trade_api_time_zone>${OPEND_FUTURE_TRADE_API_TIME_ZONE:-UTC+8}</future_trade_api_time_zone>"

    [ -n "${OPEND_WEBSOCKET_IP:-}" ] && echo "  <websocket_ip>${OPEND_WEBSOCKET_IP}</websocket_ip>"
    [ -n "${OPEND_WEBSOCKET_PORT:-}" ] && echo "  <websocket_port>${OPEND_WEBSOCKET_PORT}</websocket_port>"
    [ -n "${OPEND_WEBSOCKET_KEY_MD5:-}" ] && echo "  <websocket_key_md5>${OPEND_WEBSOCKET_KEY_MD5}</websocket_key_md5>"
    [ -n "${OPEND_WEBSOCKET_PRIVATE_KEY:-}" ] && echo "  <websocket_private_key>${OPEND_WEBSOCKET_PRIVATE_KEY}</websocket_private_key>"
    [ -n "${OPEND_WEBSOCKET_CERT:-}" ] && echo "  <websocket_cert>${OPEND_WEBSOCKET_CERT}</websocket_cert>"

    echo "  <pdt_protection>${OPEND_PDT_PROTECTION:-1}</pdt_protection>"
    echo "  <dtcall_confirmation>${OPEND_DTCALL_CONFIRMATION:-1}</dtcall_confirmation>"
    echo "</futu_opend>"
  } > "${CFG_FILE}"
fi

# Build CLI arguments
CONSOLE_MODE="${OPEND_CONSOLE:-0}"
ARGS=("-cfg_file=${CFG_FILE}")

[ -n "${OPEND_LOGIN_ACCOUNT:-}" ] && ARGS+=("-login_account=${OPEND_LOGIN_ACCOUNT}")
[ -n "${OPEND_LOGIN_REGION:-}" ] && ARGS+=("-login_region=${OPEND_LOGIN_REGION}")

if [ -n "${OPEND_LOGIN_PWD_MD5:-}" ]; then
  ARGS+=("-login_pwd_md5=${OPEND_LOGIN_PWD_MD5}")
elif [ -n "${OPEND_LOGIN_PWD:-}" ]; then
  ARGS+=("-login_pwd=${OPEND_LOGIN_PWD}")
fi

ARGS+=("-console=${CONSOLE_MODE}")

if [ "${OPEND_NO_MONITOR:-1}" = "1" ]; then
  ARGS+=("-no_monitor")
fi

# Interactive console mode: run directly in foreground (requires docker run -it)
if [ "${CONSOLE_MODE}" = "1" ]; then
  exec "${OPEND_DIR}/FutuOpenD" "${ARGS[@]}" "$@"
fi

# Headless daemon mode (-console=0):
# FutuOpenD forks to background and exits the launcher process with code 0.
# Keep PID 1 alive, forward SIGTERM/SIGINT cleanly, and exit if FutuOpenD stops.
shutdown() {
  echo "[entrypoint] Received stop signal, shutting down FutuOpenD..."
  pkill -TERM -f "${OPEND_DIR}/FutuOpenD" 2>/dev/null || true
  for _ in 1 2 3 4 5; do
    if ! pgrep -f "${OPEND_DIR}/FutuOpenD" >/dev/null 2>&1; then
      exit 0
    fi
    sleep 1
  done
  pkill -KILL -f "${OPEND_DIR}/FutuOpenD" 2>/dev/null || true
  exit 0
}
trap shutdown TERM INT

echo "[entrypoint] Starting FutuOpenD (headless mode, api=${OPEND_IP:-0.0.0.0}:${OPEND_API_PORT:-11111})..."
"${OPEND_DIR}/FutuOpenD" "${ARGS[@]}" "$@"

# Wait briefly for daemonized child process to settle
sleep 1
if ! pgrep -f "${OPEND_DIR}/FutuOpenD" >/dev/null 2>&1; then
  echo "[entrypoint] ERROR: FutuOpenD failed to stay running." >&2
  exit 1
fi

echo "[entrypoint] FutuOpenD is running."
while pgrep -f "${OPEND_DIR}/FutuOpenD" >/dev/null 2>&1; do
  sleep 2 &
  wait $! || true
done

echo "[entrypoint] FutuOpenD process exited." >&2
exit 1
