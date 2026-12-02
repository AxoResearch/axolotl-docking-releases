# Axolotl Docking — descargas

Este repositorio existe para una sola cosa: **repartir los instaladores**. El código de la
app vive en un repositorio privado, y las descargas tienen que ser públicas o nadie podría
instalar nada. Separarlos deja el código cerrado y las descargas abiertas, sin tener que
abrir uno para conseguir lo otro.

Aquí no se desarrolla nada. Si buscas el código fuente o quieres reportar un fallo, escribe
a [axolotldiscovery.com](https://axolotldiscovery.com).

## Instalar

| Sistema | Qué hacer |
|---|---|
| **Windows 10/11** | Descarga `AxolotlDocking-Windows.zip` de [la última versión](../../releases/latest), descomprímelo y haz doble clic en `instalar-windows.bat`. |
| **macOS** | Descarga `AxolotlDocking-Mac.zip`, descomprímelo y abre `Instalar Axolotl Docking.command` (clic derecho → Abrir, la primera vez). |
| **Linux / WSL** | Pega esto en una terminal: |

```bash
curl -fsSL https://raw.githubusercontent.com/AxoResearch/axolotl-docking-releases/main/install.sh | bash
```

Necesitas internet (descarga 2–3 GB), unos **6 GB libres** y entre 15 y 30 minutos. Al
terminar, `Docking verificar` corre un docking de prueba y debe decir **«Todo está listo»**.

## Qué hay en cada versión

| Archivo | Qué es |
|---|---|
| `AxolotlDocking-Windows.zip` | prepara WSL2 y lanza la instalación |
| `AxolotlDocking-Mac.zip` | instalador de doble clic |
| `AxolotlDocking-Linux.sh` | el mismo `install.sh`, por si prefieres descargarlo |
| `axolotl-docking.tar.gz` | la app. La baja el instalador; no hace falta a mano |
| `SHA256SUMS.txt` | huellas para comprobar que te llegó lo que publicamos |

Los tres instaladores son envoltorios finos: ninguno trae la app dentro, los tres acaban
ejecutando el mismo `install.sh` de este repositorio. Así hay una sola ruta de instalación
que mantener, en vez de tres que se desincronizan.

### Comprobar la descarga

```bash
sha256sum -c SHA256SUMS.txt --ignore-missing
```

## Nota sobre los avisos de Windows y macOS

Los instaladores **no están firmados**, así que ambos sistemas avisan de que vienen de un
«desarrollador no identificado». Es esperable y no indica nada malo: firmarlos requiere un
certificado de pago que todavía no tenemos. Los dos son scripts de texto que puedes abrir
con un editor y leer enteros antes de ejecutarlos, cosa que con un ejecutable firmado no
podrías hacer.
