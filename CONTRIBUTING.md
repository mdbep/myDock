# Contribuir a myDock

Gracias por querer mejorar myDock. Esta página explica cómo avisar de un error, proponer una idea
y enviar un cambio.

## Avisar de un error

Abre un aviso en [Issues](https://github.com/mdbep/myDock/issues) con:

- **Versión de macOS** (`sw_vers -productVersion`) y modelo de Mac.
- **Qué hiciste, qué esperabas y qué pasó.** Los pasos para repetirlo, uno por línea.
- **Una captura o grabación** si es un fallo visual.
- **El registro**, si puedes: cierra myDock y ábrelo con el registro activado, repite el fallo y
  adjunta el archivo.

  ```bash
  MYDOCK_LOG=/tmp/mydock.log /Applications/myDock.app/Contents/MacOS/myDock
  ```

> [!IMPORTANT]
> Para fallos del fondo de cristal (el fondo no se actualiza, se queda con una imagen antigua),
> describe lo que ves en pantalla o grábalo con otro dispositivo. Las capturas de pantalla
> recomponen el cristal y salen bien aunque en pantalla se vea mal.

Antes de abrir un aviso, mira [Solución de problemas](docs/solucion-de-problemas.md): puede que ya
esté resuelto.

## Proponer una idea

Abre un aviso contando qué echas en falta y para qué lo usarías. Si es un widget nuevo, indica de
dónde saldrían los datos: myDock solo usa servicios que no piden clave ni cuenta.

## Enviar un cambio

1. Haz un *fork* y crea una rama a partir de `main`.
2. Lee [Desarrollo](docs/desarrollo.md): estructura del código, compilación y pruebas.
3. Compila y prueba el cambio sin tocar tu Dock:

   ```bash
   ./build.sh
   ```

   ```bash
   build/myDock.app/Contents/MacOS/myDock --snapshot /tmp/prueba.png --lift 110
   ```

4. Abre un *pull request* que explique qué cambia y por qué. Si cambia algo visible, adjunta una
   captura del antes y el después.

### Criterios

- **Sin dependencias externas.** El paquete no tiene ninguna y así debe seguir.
- **Sin claves ni cuentas.** Los datos salen de servicios públicos gratuitos.
- **Nada sale del Mac sin motivo.** Un widget solo pide a la red lo que necesita para pintarse, y
  solo mientras está a la vista. Si tu cambio añade una conexión, anótala en
  [docs/permisos-y-privacidad.md](docs/permisos-y-privacidad.md#qué-sale-a-la-red).
- **Las interfaces internas de macOS, con alternativa.** Si usas una función no documentada,
  compruébala al arrancar y deja un comportamiento razonable para cuando no exista. Anótala en la
  tabla de [Desarrollo](docs/desarrollo.md#interfaces-internas-de-macos).
- **Interfaz y comentarios en español**, como el resto del código.
- **Documenta lo que cambias.** Si añades un widget o un ajuste, actualiza
  [docs/widgets.md](docs/widgets.md) o [docs/uso.md](docs/uso.md).
