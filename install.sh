#!/usr/bin/env bash
# ============================================================================
#  Axolotl Docking — instalador de una línea (WSL / Linux / macOS)
#
#    curl -fsSL https://raw.githubusercontent.com/AxoResearch/axolotl-docking-releases/main/install.sh | bash
#
#  Opciones (después de "bash -s --"):
#    --solo-app      instala sólo el comando Docking (sin conda/smina/ADFR)
#    --sin-adfr      no instala ADFRsuite      --sin-smina   no instala smina
#  Variables:  AXD_HOME (carpeta de instalación, por defecto ~/.axolotl-docking)
#              AXD_PAQUETE (URL del .tar.gz de la app)   AXD_ENV (entorno conda)
#
#  La app NO se clona de git: se baja como paquete del repositorio público de
#  versiones. El código vive en un repositorio privado, así que un cliente no puede
#  clonarlo —y no debería necesitarlo—. El paquete siempre se pide a `latest`, de modo
#  que este archivo no hay que tocarlo al publicar una versión nueva.
#
#  macOS: funciona igual (conda/smina/ADFRsuite tienen build de Mac), con una
#  salvedad en Apple Silicon: smina (conda-forge) ya es nativo, pero ADFRsuite
#  sólo trae build Intel y corre vía Rosetta 2 (el instalador la activa si falta).
# ============================================================================
set -euo pipefail

# Pone la app nueva (RAIZ, ya desempaquetada) en DEST. Si algo falla a medias, deja la
# instalación anterior en pie y devuelve 1.
#
# El caso real es el disco lleno: RAIZ vive en un directorio temporal y DEST en el home, que
# suele ser otro disco, y `mv` entre discos COPIA y luego borra. Con el disco lleno la copia
# se queda a medias. Antes el script movía la instalación a .anterior y copiaba sin vuelta
# atrás, así que quien actualizaba con el disco lleno se quedaba con la app rota y sin la
# versión que ya funcionaba, aunque el comentario de arriba decía lo contrario.
#
# Cada orden lleva su `||`: esta función se llama dentro de un `if`, donde `set -e` no actúa.
reemplazar_instalacion() {
  local RAIZ="$1" DEST="$2"
  rm -rf "$DEST.anterior"
  if [ -d "$DEST" ]; then
    mv "$DEST" "$DEST.anterior" || return 1       # un renombrado en el mismo disco: no copia
  fi
  if mkdir -p "$(dirname "$DEST")" && mv "$RAIZ" "$DEST"; then
    rm -rf "$DEST.anterior"
    return 0
  fi
  rm -rf "$DEST"                                   # lo que haya quedado a medias
  if [ -d "$DEST.anterior" ]; then
    mv "$DEST.anterior" "$DEST"
  fi
  return 1
}

main() {
  local PAQUETE="${AXD_PAQUETE:-https://github.com/AxoResearch/axolotl-docking-releases/releases/latest/download/axolotl-docking.tar.gz}"
  local DEST="${AXD_HOME:-$HOME/.axolotl-docking}"
  local SOLO_APP=0 EXTRA=()
  for a in "$@"; do
    case "$a" in
      --solo-app) SOLO_APP=1 ;;
      --sin-adfr|--sin-smina) EXTRA+=("$a") ;;
      *) echo "Opción desconocida: $a" ;;
    esac
  done

  R=$'\033[38;5;205m'; V=$'\033[32m'; A=$'\033[33m'; N=$'\033[0m'
  echo "${R}"
  echo "   ( \\    / )   AXOLOTL DISCOVERY"
  echo "    \\ \\__/ /    Instalando la app de terminal 'Docking'…"
  echo "${N}"

  local SO; SO="$(uname -s)"
  case "$SO" in
    Linux)
      grep -qi microsoft /proc/version 2>/dev/null || echo "${A}· No parece WSL; sigo igual (Linux nativo también funciona).${N}"
      ;;
    Darwin)
      echo "${A}· macOS detectado.${N} El pipeline de docking funciona igual (conda + smina + ADFRsuite"
      echo "  tienen build de Mac); en Apple Silicon, ADFRsuite corre vía Rosetta 2."
      ;;
    *)
      echo "✘ Esto se instala en WSL, Linux nativo o macOS. '$SO' no está soportado."; exit 1 ;;
  esac

  # --- dependencias mínimas del sistema
  local falta=()
  for c in git python3 curl tar; do command -v "$c" >/dev/null || falta+=("$c"); done
  if [ ${#falta[@]} -gt 0 ]; then
    if [ "$SO" = "Darwin" ]; then
      echo "✘ Falta(n): ${falta[*]}. En macOS, instala las herramientas de línea de comandos de Xcode"
      echo "  ('xcode-select --install') y vuelve a correr este instalador."
      exit 1
    fi
    echo "· Instalando dependencias del sistema: ${falta[*]} (puede pedir tu contraseña)"
    sudo apt-get update -qq && sudo apt-get install -y -qq "${falta[@]}"
  fi

  # --- comprobaciones previas: mejor avisar ahora que fallar a los 15 minutos
  if [ "$SOLO_APP" = 0 ]; then
    local LIBRE_KB; LIBRE_KB="$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2 {print $4}')"
    if [ -n "$LIBRE_KB" ] && [ "$LIBRE_KB" -lt 6000000 ]; then
      echo "${A}✘ Poco espacio en disco: $((LIBRE_KB / 1024 / 1024)) GB libres en $HOME; se necesitan unos 6 GB.${N}"
      echo "  Libera espacio y vuelve a correr el instalador (lo ya instalado se respeta)."
      exit 1
    fi
    if ! curl -fsSI -m 15 https://github.com >/dev/null 2>&1; then
      echo "${A}✘ No hay conexión con github.com.${N} Revisa tu internet, tu VPN o el proxy de tu red y vuelve a correr el instalador."
      exit 1
    fi
    if [ "$SO" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null && ! grep -qi wsl2 /proc/version 2>/dev/null; then
      echo "${A}⚠ Parece WSL 1: la instalación es lenta y algunas herramientas pueden fallar.${N}"
      echo "  Pasa Ubuntu a WSL 2 desde PowerShell:  wsl --set-version Ubuntu 2"
    fi
  fi

  # --- código: si se corre desde un clon, se usa ese; si no, se clona
  local AQUI=""
  if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi
  if [ -n "$AQUI" ] && [ -f "$AQUI/bin/Docking" ] && [ -z "${AXD_HOME:-}" ]; then
    DEST="$AQUI"
    echo "${V}✔${N} Usando el código de esta carpeta: $DEST"
  else
    echo "· Descargando la app → $DEST"
    local TMP; TMP="$(mktemp -d)"
    trap 'rm -rf "$TMP"' RETURN
    if ! curl -fL --retry 3 --retry-delay 2 -o "$TMP/app.tar.gz" "$PAQUETE"; then
      echo "${A}✘ No pude descargar la app.${N} Revisa tu internet, tu VPN o el proxy de tu red."
      echo "  Si el problema sigue, la dirección era:"
      echo "  $PAQUETE"
      exit 1
    fi
    if ! tar -tzf "$TMP/app.tar.gz" >/dev/null 2>&1; then
      echo "${A}✘ El archivo descargado no es un paquete válido.${N} Vuelve a intentarlo;"
      echo "  suele ser una descarga cortada o un portal de wifi que devolvió otra página."
      exit 1
    fi
    # Se desempaqueta aparte y se mueve al final (reemplazar_instalacion): si algo falla a
    # medias, la instalación anterior se restaura en vez de quedar medio sobrescrita.
    mkdir -p "$TMP/x"
    tar -xzf "$TMP/app.tar.gz" -C "$TMP/x"
    local RAIZ="$TMP/x"
    # el tar trae una carpeta raíz con el nombre y la versión; si es así, se entra
    if [ ! -f "$RAIZ/bin/Docking" ]; then
      local UNICA; UNICA="$(find "$TMP/x" -mindepth 1 -maxdepth 1 -type d | head -1)"
      [ -n "$UNICA" ] && [ -f "$UNICA/bin/Docking" ] && RAIZ="$UNICA"
    fi
    if [ ! -f "$RAIZ/bin/Docking" ]; then
      echo "${A}✘ El paquete no tiene la forma esperada.${N} Avísanos: es un fallo nuestro, no tuyo."
      exit 1
    fi
    # los proyectos del usuario NO viven aquí dentro, así que es seguro reemplazar
    if ! reemplazar_instalacion "$RAIZ" "$DEST"; then
      echo "${A}✘ No pude copiar la app a $DEST.${N} Lo más probable es que no quede espacio en el disco."
      if [ -d "$DEST" ]; then
        echo "  Se conservó la versión que ya tenías: sigue funcionando."
      fi
      echo "  Libera espacio y vuelve a correr este mismo instalador."
      exit 1
    fi
  fi
  chmod +x "$DEST/bin/"* "$DEST/scripts/"*.sh "$DEST/"*.sh 2>/dev/null || true

  # --- comando "Docking" (y "docking") en ~/.local/bin
  mkdir -p "$HOME/.local/bin"
  ln -sf "$DEST/bin/Docking" "$HOME/.local/bin/Docking"
  ln -sf "$DEST/bin/Docking" "$HOME/.local/bin/docking"

  # --- bloque en el/los rc de la shell (PATH para el comando, smina y ADFRsuite)
  # macOS usa zsh por defecto desde Catalina (y suele tener además un .bash_profile
  # de instalaciones viejas); Linux/WSL casi siempre bash. Se escribe en todos los
  # que existan o correspondan a $SHELL, para no fallar por adivinar mal.
  local RCS=("$HOME/.bashrc")
  if [ "$SO" = "Darwin" ]; then
    RCS=("$HOME/.zshrc")
    [ -f "$HOME/.bash_profile" ] && RCS+=("$HOME/.bash_profile")
    [[ "${SHELL:-}" == */bash ]] && RCS+=("$HOME/.bashrc")
  fi
  for RC in "${RCS[@]}"; do
    touch "$RC"
    # (se reescribe en cada instalación para corregir versiones viejas del bloque)
    sed -i.bak '/# >>> axolotl-docking >>>/,/# <<< axolotl-docking <<</d' "$RC" && rm -f "$RC.bak"
    cat >> "$RC" <<'BLOQUE'

# >>> axolotl-docking >>>
# ADFRsuite (y tools/bin) van AL FINAL: ADFRsuite trae su propio "python" 2.7 que taparía al de conda
export PATH="$HOME/.local/bin:$PATH:$HOME/tools/bin:$HOME/tools/ADFRsuite-1.0/bin"
alias dock='Docking'
# <<< axolotl-docking <<<
BLOQUE
    echo "${V}✔${N} PATH y alias actualizados en $RC"
  done
  export PATH="$HOME/.local/bin:$PATH"

  # --- configuración: si ya hay un entorno de docking, lo reutiliza
  python3 - "$DEST" <<'PY'
import json, os, subprocess, sys
conf_dir = os.path.expanduser("~/.config/axolotl-docking"); os.makedirs(conf_dir, exist_ok=True)
f = os.path.join(conf_dir, "config.json")
c = json.load(open(f)) if os.path.exists(f) else {}
if os.environ.get("AXD_ENV"):
    c["entorno"] = os.environ["AXD_ENV"]
elif "entorno" not in c:
    envs = []
    for base in ("~/miniforge3", "~/mambaforge", "~/miniconda3", "~/anaconda3"):
        d = os.path.expanduser(base + "/envs")
        if os.path.isdir(d):
            envs += os.listdir(d)
    previos = [e for e in envs if e.lower().replace("_", "-") in ("axolotl-docking", "axolot-docking")]
    c["entorno"] = previos[0] if previos else "axolotl-docking"
    if previos:
        print(f"✔ Encontré tu entorno existente '{previos[0]}': lo usaré.")
json.dump(c, open(f, "w"), indent=2)
PY

  local RC_ENTORNO=0
  if [ "$SOLO_APP" = 0 ]; then
    bash "$DEST/scripts/instalar_entorno.sh" "${EXTRA[@]+"${EXTRA[@]}"}" || RC_ENTORNO=$?
  else
    echo "· Instalación sólo de la app. Para el entorno después:  Docking entorno"
  fi

  if [ "$RC_ENTORNO" != 0 ]; then
    echo
    echo "${A}⚠ El entorno no quedó completo.${N} Es seguro volver a correr este mismo instalador: retoma donde se quedó."
    echo "  Si se repite, copia las líneas con ✘ de arriba y mándalas a quien te dio el curso."
    echo "  Para ver qué falta:  Docking entorno"
    exit "$RC_ENTORNO"
  fi
  echo
  echo "${V}✔ Listo.${N} Abre una terminal nueva (o corre: source ${RCS[0]}) y escribe:"
  echo
  echo "      ${R}Docking${N}"
  echo
  echo "  Antes de empezar, comprueba que todo funciona (hace un docking de prueba, ~2 min):"
  echo
  echo "      ${R}Docking verificar${N}"
  echo
}

main "$@"
