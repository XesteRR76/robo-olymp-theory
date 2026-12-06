#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="robo-olymp-theory"
INSTALL_DIR="${HOME}/.local/share/${APP_NAME}"
BIN_DIR="${HOME}/.local/bin"
DESKTOP_DIR="${HOME}/.local/share/applications"

if [ ! -d "${SCRIPT_DIR}/bundle" ]; then
  echo "Ошибка: каталог bundle/ не найден рядом со скриптом install.sh."
  echo "Распакуйте архив RoboOlympTheory-linux-x86_64.tar.gz и запустите ./install.sh внутри него."
  exit 1
fi

echo "Установка RoboOlymp Theory в ${INSTALL_DIR}..."
mkdir -p "${INSTALL_DIR}" "${BIN_DIR}" "${DESKTOP_DIR}"
rm -rf "${INSTALL_DIR:?}/"*
cp -a "${SCRIPT_DIR}/bundle/." "${INSTALL_DIR}/"

cat > "${BIN_DIR}/${APP_NAME}" <<EOF
#!/usr/bin/env bash
export GDK_BACKEND="\${GDK_BACKEND:-wayland,x11}"
exec "${INSTALL_DIR}/robo_olymp_theory" "\$@"
EOF
chmod +x "${BIN_DIR}/${APP_NAME}"
chmod +x "${INSTALL_DIR}/robo_olymp_theory"

if [ -f "${SCRIPT_DIR}/robo-olymp-theory.desktop" ]; then
  sed "s|^Exec=.*|Exec=${BIN_DIR}/${APP_NAME} %U|" \
    "${SCRIPT_DIR}/robo-olymp-theory.desktop" > "${DESKTOP_DIR}/${APP_NAME}.desktop"
fi

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "${DESKTOP_DIR}" || true
fi

echo "Готово! Запуск: ${BIN_DIR}/${APP_NAME} (или из меню приложений «RoboOlymp Theory»)."
