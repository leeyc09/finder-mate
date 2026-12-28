<img src="docs/icon.png" width="96" alt="">

# Finder Mate

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · **Español**

Finder Mate añade a Finder, en macOS, una **barra de pestañas, modo dual, etiquetas de color, Visor, cortar y pegar, y copia de rutas**.

> [!WARNING]
> **Antes de instalar**
>
> - El **modo básico** deja activadas las funciones de seguridad del Mac.
> - El **modo completo** exige **desactivar SIP y la validación de bibliotecas**. Esto reduce la seguridad de todo el Mac.
> - Necesita un chip de Apple. No está notarizado por Apple y se ha probado en un solo Mac.
>
> [Más información](#️-lee-esto-antes-de-instalar)

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

**[Sitio web](https://leeyc09.github.io/finder-mate/?lang=es)**

![Pestañas, etiquetas de color, modo dual, mover archivos y Visor](docs/demo.gif)

[Verlo en vídeo](https://leeyc09.github.io/finder-mate/demo.mp4)

## Dos modos

|  | Modo básico | Modo completo |
|---|---|---|
| Funciones de seguridad del Mac | **siguen activadas** | SIP y validación de bibliotecas desactivadas |
| Versión de Finder | cualquiera (macOS 14 o posterior) | solo `1865.1.20` |
| Mover archivos con `⌘X` `⌘V`, copiar rutas, menú contextual | ✓ | ✓ |
| Modo dual | ✓ dos ventanas juntas | ✓ en una sola ventana |
| Visor | ✓ sencillo: sin deslizamiento y con una ventana nueva cada vez | ✓ |
| Barra de pestañas, etiquetas de color, barra del Dock | – | ✓ |

**¿Qué modo se instala?**

- Si tu Mac ya permite el modo completo, se instala ese. Si no, se instala el básico.
- Para elegir tú el modo básico, ejecuta `./install.sh --basic`.

**Si usas el modo básico**

- Activa una vez el menú contextual: ajustes de Finder Mate → **Activar…**.
- Aún no se ha probado en un Mac con SIP activado. [Cuéntanos cómo te fue](https://github.com/leeyc09/finder-mate/issues/new/choose).

## Por qué existe

[TotalFinder](https://totalfinder.binaryage.com/) mejoró Finder durante muchos años. Su creador, BinaryAge, [anunció el fin del desarrollo en enero de 2021](https://blog.binaryage.com/totalfinder-totalspaces-future/), y la lista de sistemas compatibles de su web se detiene en macOS 13.

Cuando actualicé mi Mac a macOS 27.2, TotalFinder 1.15.1 dejó de funcionar bien: por ejemplo, el botón de cerrar de las ventanas no respondía. Por eso reescribí desde cero, para macOS 27.2, las funciones que usaba a diario.

No contiene código, imágenes ni funciones de licencia de TotalFinder. Es un proyecto personal, sin relación con BinaryAge ni con Apple.

## ⚠️ Lee esto antes de instalar

**El modo completo exige desactivar funciones de seguridad del Mac.**

Introduce código en Finder, y para ello la protección de integridad del sistema (SIP) y la validación de bibliotecas deben estar desactivadas.<br>
Esto **reduce la seguridad de todo el Mac**, no solo de Finder. Si no tienes claro qué significa, usa el modo básico.

**En ambos modos**

- No se recomienda en un Mac de trabajo ni en uno con datos importantes.
- Es una versión temprana (0.5), hecha por una persona y probada en un solo Mac.
- No tiene garantía, así que haz antes una copia de seguridad.

## Requisitos

| Elemento | Requisito |
|---|---|
| Mac | Chip de Apple (Intel no es compatible) |
| macOS | 14 o posterior. **Probado solo en 27.2** |
| Finder | Modo básico: cualquier versión. Modo completo: solo `1865.1.20` |
| Herramientas | Solo para compilarlo tú: Xcode y un certificado `Apple Development` |

Para ver tu versión de Finder:

```bash
defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion
```

Necesitas un certificado **solo para compilarlo tú**. La versión descargable no necesita ni Xcode ni certificado.

1. En Xcode, abre **Settings → Accounts** y añade tu cuenta de Apple.
2. Elige **Manage Certificates… → + → Apple Development**.

## Funciones

### En ambos modos

| Función | Cómo se usa |
|---|---|
| Modo dual | `⌘U`. Muestra dos carpetas lado a lado |
| Cortar y pegar | `⌘X` y luego `⌘V`, o el menú contextual |
| Copiar ruta | Clic derecho → Copiar ruta. Ruta, URL, HFS, Windows o nombre |
| Visor | <kbd>⌃⌥V</kbd>. Finder sube desde la parte inferior de la pantalla, desde cualquier app |
| Aviso de actualizaciones | Comprueba una vez al día y te avisa si hay una versión nueva. La instalas tú |

### Solo en el modo completo

| Función | Cómo se usa |
|---|---|
| Barra de pestañas | Siempre visible sobre la ventana. Arrastra las pestañas para ordenarlas o saca una para crear una ventana |
| Pestaña nueva | `⌘T` o `+`. Abre la carpeta que estás viendo |
| Reabrir una pestaña cerrada | `⇧⌘T` |
| Restaurar pestañas | Tus ventanas y pestañas vuelven al reiniciar Finder |
| Barra de pestañas compacta | Ajustes → Pestañas (desactivada por omisión) |
| Cambiar de pestaña por número | De `⌘1` a `⌘9` (desactivado por omisión) |
| Etiquetas de color | Colorea los nombres de archivo según su etiqueta |
| Barra lateral en color | Muestra iconos de carpeta reales en lugar de símbolos |
| Barra de progreso en el Dock | Muestra el progreso de copia en el icono de Finder |

### Modo dual
![Modo dual](docs/dual.png)

### Etiquetas de color en la vista de iconos
![Etiquetas de color en la vista de iconos](docs/icons.png)

### Menú contextual
<img src="docs/menu.png" width="280" alt="Menú contextual">

### Ajustes
<img src="docs/settings-es.png" width="520" alt="Ajustes">

Elige <b>Ajustes…</b> en el icono de Finder Mate de la barra de menús, o abre la app otra vez. Las demás capturas son de un Mac en coreano.

### Idiomas

Español, English, 한국어, 日本語 y 简体中文. Finder Mate usa el idioma de macOS, o puedes elegir otro en **General → Idioma**. En los demás idiomas aparece en inglés.

Las traducciones están en `lang/*.lproj/Localizable.strings`. Si algo suena raro, abre una incidencia.

## Instalación

### 1. Cambiar los ajustes de seguridad (solo modo completo)

El Mac de pruebas tiene los tres ajustes siguientes. No he comprobado si bastaría con algunos de ellos.

1. Apaga el Mac, mantén pulsado el botón de encendido y elige **Opciones → Continuar** para entrar en la recuperación.
2. Abre **Utilidades → Terminal**, ejecuta esto y reinicia.
   ```bash
   csrutil disable
   ```
3. Después de reiniciar, ejecuta esto en Terminal y reinicia otra vez.
   ```bash
   sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true
   sudo nvram boot-args=-arm64e_preview_abi
   ```
   Si ya usas `boot-args`, compruébalo antes con `nvram boot-args`. El comando anterior sobrescribe los valores existentes.

### 2. Instalar

#### Opción 1. Descargar (sin Xcode)

1. Obtén `FinderMate-<versión>.zip` en la [última versión](https://github.com/leeyc09/finder-mate/releases/latest) y ábrelo.
2. En Terminal, escribe `bash` y un espacio.
3. Arrastra `install.sh` desde la carpeta a la ventana de Terminal y pulsa Intro.

**Read Me First.html**, en la misma carpeta, explica los pasos en cinco idiomas.

Para comprobar antes la descarga, compara el resultado de este comando con el SHA-256 de las notas de la versión:

```bash
shasum -a 256 ~/Downloads/FinderMate-*.zip
```

La descarga no está notarizada por Apple, así que macOS la bloquea. El instalador lo explica y pregunta antes de quitar el bloqueo.

#### Opción 2. Compilar desde el código fuente

```bash
git clone https://github.com/leeyc09/finder-mate.git
cd finder-mate
./install.sh
```

Qué hace `install.sh`:

1. Comprueba este Mac y te dice qué falta.
2. Compila la app y la prueba.
3. La instala. macOS pide la contraseña si hay que poner algo en `/Library/ScriptingAdditions`.

No cambia los ajustes de seguridad. Para hacer solo las comprobaciones, usa `./install.sh --check`.

Para ver si funciona cada parte instalada, usa `./install.sh --status`. Comprueba los archivos, la app, el menú contextual (o la parte dentro del Finder en el modo completo) y el permiso de Accesibilidad.

<details>
<summary>Instalar a mano</summary>

```bash
./build.sh                  # la app
./inside/build.sh           # la parte que entra en Finder
./inside/build.sh payload   # la prueba y, si pasa, la instala en tu carpeta de usuario

sudo mkdir -p /Library/ScriptingAdditions
sudo ditto inside/build/FinderMate.osax /Library/ScriptingAdditions/FinderMate.osax
sudo chown -R root:wheel /Library/ScriptingAdditions/FinderMate.osax

mkdir -p ~/Applications
ditto "build/Finder Mate.app" ~/Applications/"Finder Mate.app"
open ~/Applications/"Finder Mate.app"
```

</details>

Durante la prueba aparecen un momento varias ventanas de Finder simuladas. Es una prueba de seguridad; deja que termine.

Si usas TotalFinder, ciérralo antes y quítalo de los ítems de inicio. Mientras esté abierto, Finder Mate espera y no entra en Finder.

### 3. Conceder permisos

| Permiso | Para qué sirve | Dónde se activa |
|---|---|---|
| **Accesibilidad** | Recibe `⌘X` y `⌘V` para mover archivos | Ajustes del Sistema → Privacidad y seguridad → Accesibilidad |
| **Automatización (Finder)** | Lee las rutas de los archivos seleccionados y añade funciones a Finder | Permítelo cuando macOS lo pida |
| **Notificaciones** (opcional) | Avisa de una versión nueva | Permítelo cuando macOS lo pida, la primera vez que se encuentre una versión nueva |
| **Ítem de inicio** (opcional) | Se abre al encender el Mac | Ajustes de Finder Mate → General |

Si macOS pregunta si quieres permitir un comando de «adición de scripts», permítelo. Hace falta para añadir funciones a Finder.

La instalación ha terminado cuando el estado de la pestaña **General** es **En funcionamiento** (o **Modo básico**, en el modo básico).

### Internet y privacidad

- **Solo usa internet para buscar actualizaciones.** Una vez al día, y cada vez que se abre, pregunta a GitHub cuál es la última versión.
- **No envía nada sobre tus archivos ni tus ajustes.** GitHub ve tu dirección IP, como en cualquier conexión.
- **Para desactivarlo:** **General → Buscar actualizaciones una vez al día**
- **Las rutas de las carpetas abiertas se quedan en este Mac.** Sirven para restaurar las pestañas y se borran al desactivar la función en **Ajustes → Pestañas**.<br>Se guardan en: `~/Library/Application Support/Finder Mate/tabs.json`

## Solución de problemas

| Problema | Qué comprobar |
|---|---|
| Estado: **Versión de Finder no compatible** | El modo completo no es compatible con esta versión de Finder. Puede ocurrir tras actualizar macOS. Ejecuta `./install.sh --basic` para usar el modo básico |
| No aparecen la barra de pestañas ni los colores | Requieren el modo completo. Consulta [Dos modos](#dos-modos) |
| En el modo básico no aparece el menú contextual | Pulsa **Activar…** en los ajustes |
| Estado: **Bloqueado: las firmas no coinciden** | Ejecuta de nuevo `inside/build.sh` e `inside/build.sh payload` con el mismo certificado y vuelve a instalar |
| Estado: **Necesita permiso para automatizar Finder** | Comprueba el permiso de automatización |
| `⌘X` o `⌘V` no funcionan | Comprueba el permiso de accesibilidad |
| El teclado y el ratón dejan de funcionar al quitar el permiso de Accesibilidad (0.3 y anteriores) | Reinicia el Mac y actualiza a la 0.3.1 o posterior. En versiones anteriores, cierra Finder Mate antes de desactivar o quitar el permiso |
| Finder se comporta de forma extraña | Desactiva **Funcionar dentro de Finder** en los ajustes. Finder vuelve a la normalidad al instante |

Si Finder se cierra dos veces en un minuto, Finder Mate se detiene por sí solo.

## Actualizar

Si usaste la descarga, obtén la versión nueva y ejecuta su `install.sh` de la misma forma. Si lo compilaste, ejecuta esto en la carpeta `finder-mate`:

```bash
git pull && ./install.sh
```

Compila e instala la versión nueva, y Finder cambia a ella al instante. El script avisa si hay que reiniciar Finder.

## Desinstalar

1. En los ajustes, desactiva **Funcionar dentro de Finder** (modo completo) y **Abrir al iniciar sesión**, y cierra la app.
2. Borra los archivos.
   ```bash
   sudo rm -rf /Library/ScriptingAdditions/FinderMate.osax
   rm -rf ~/Applications/"Finder Mate.app" ~/Library/"Application Support"/"Finder Mate"
   defaults delete local.findermate
   ```
3. Si cambiaste los ajustes de seguridad para el modo completo, restáuralos. **Hazlo siempre, salvo que otra app los necesite desactivados.**
   ```bash
   sudo defaults delete /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation
   sudo nvram -d boot-args
   ```
   Después ejecuta `csrutil enable` en Terminal, en la recuperación, y reinicia.

## Lo que aún no funciona

- Etiquetas de color en la vista de galería
- Color en algunos iconos de la barra lateral, como iCloud, AirDrop, Red y Papelera
- Tamaño y posición libres para Visor, y cambiar otros atajos que no sean el de Visor
- No se ha probado con dos pantallas ni Visor sobre apps a pantalla completa

[SPEC.md](SPEC.md) (en coreano) explica cómo funciona y cómo se hizo.

## Opiniones

¿Ha funcionado o no? En ambos casos nos ayuda saberlo.

- [Enviar el resultado de la instalación](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)
- [Avisar de un error](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- [Corregir una traducción](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)
- Código: [CONTRIBUTING.md](CONTRIBUTING.md)
- Problemas de seguridad: [SECURITY.md](SECURITY.md)

## Apoyo

Si te resulta útil, puedes invitarme a un café. ☕️

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

## Licencia

[GPL-3.0](LICENSE). Puedes usarlo y modificarlo libremente. Si distribuyes una versión modificada, debes publicar su código con la misma licencia.

---

TotalFinder es un nombre de BinaryAge. Finder y macOS son nombres o marcas de Apple Inc.
