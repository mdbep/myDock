# Uso

Todo lo que se puede hacer con myDock: gestos, menús, carpetas, vistas previas, ventanas, varias
pantallas, ajustes y copia de seguridad.

[← Volver al README](../README.md)

- [Dónde está cada cosa](#dónde-está-cada-cosa)
- [Clics y arrastres](#clics-y-arrastres)
- [Menús de clic derecho](#menús-de-clic-derecho)
- [Carpetas](#carpetas)
- [Vistas previas de ventanas](#vistas-previas-de-ventanas)
- [Ventanas maximizadas y pantalla completa](#ventanas-maximizadas-y-pantalla-completa)
- [Ocultar el Dock de macOS](#ocultar-el-dock-de-macos)
- [Ocultación automática](#ocultación-automática)
- [Varias pantallas](#varias-pantallas)
- [Ajustes](#ajustes)
- [Copia de seguridad](#copia-de-seguridad)

## Dónde está cada cosa

myDock no tiene icono en el Dock ni ventana principal. Se maneja desde dos sitios:

- **El icono de la barra de menús** (un Dock): **Ajustes de myDock…**, **Galería de widgets…**,
  **Acerca de myDock** y **Salir de myDock**.
- **Clic derecho en un hueco del Dock** (o en un separador): **Añadir widget**, **Añadir
  espaciador**, **Galería de widgets…**, **Ajustes de myDock…** y **Salir de myDock**.

Abrir myDock otra vez desde Finder o Spotlight mientras está en marcha abre sus ajustes.

El Dock se ordena así, de izquierda a derecha: Finder, tus elementos fijados (apps, carpetas,
archivos, widgets y espaciadores), las apps abiertas que no están fijadas y la papelera.

## Clics y arrastres

| Acción | Resultado |
| --- | --- |
| Clic en una app | La abre o la trae al frente. Rebota hasta que se abre |
| Clic en una carpeta | Abre su contenido en un [contenedor](#carpetas) |
| Clic en un archivo | Lo abre con su app |
| Clic en un widget | Abre su panel. Cafeína y Acción rápida actúan directamente |
| Clic en la papelera | La abre en Finder |
| Arrastrar un elemento | Lo reordena. Los demás le abren hueco |
| Arrastrarlo hacia arriba | Aparece la etiqueta **Quitar**; al soltar, se quita del Dock |
| Arrastrar una app abierta sin fijar a la zona fijada | La fija en ese sitio |
| Soltar apps, carpetas o archivos de Finder en el Dock | Los fija donde los sueltes |
| Soltar archivos sobre una app | Los abre con ella (el icono se oscurece para indicarlo) |
| Soltar archivos sobre la papelera | Los traslada a la papelera |
| Arrastrar una tarjeta de la galería al Dock | Añade el widget en ese sitio |
| Pasar el cursor | Magnificación y nombre del elemento |
| Dejar el cursor sobre una app con dos o más ventanas | [Vistas previas](#vistas-previas-de-ventanas) |

Finder, la papelera y los separadores no se pueden mover ni quitar arrastrando: se muestran u
ocultan en Ajustes → Comportamiento → Contenido.

> [!WARNING]
> Soltar archivos sobre la papelera los traslada sin preguntar. Siguen en la papelera hasta que la
> vacíes.

<img src="images/magnify.gif" alt="Magnificación al pasar el cursor" width="100%">

## Menús de clic derecho

| Sobre | Opciones |
| --- | --- |
| Finder | **Nueva ventana de Finder** |
| Una app fijada | **Abrir** (o **Mostrar**, si está abierta), **Mostrar en Finder**; si está abierta, **Ocultar**, **Salir** y **Forzar salida**; **Quitar del Dock** |
| Una app abierta sin fijar | **Mantener en el Dock** y las mismas opciones de app |
| Una carpeta o archivo | **Abrir**, **Mostrar en Finder**, **Quitar del Dock** |
| Un widget | Sus acciones rápidas, **Configurar…**, **Duplicar**, **Tamaño**, **Quitar widget** |
| Un espaciador | **Quitar espaciador** |
| La papelera | **Abrir papelera**, **Vaciar papelera…** |
| Un hueco o un separador | **Añadir widget**, **Añadir espaciador**, **Galería de widgets…**, **Ajustes de myDock…**, **Salir de myDock** |

Los **espaciadores** son huecos vacíos para agrupar iconos. Se mueven arrastrando, como cualquier
otro elemento.

## Carpetas

Al pulsar una carpeta del Dock se abre un contenedor con su contenido.

<table>
<tr>
<td width="50%"><img src="images/carpeta.png" alt="Carpeta en cuadrícula"></td>
<td width="50%"><img src="images/carpeta-lista.png" alt="Carpeta en lista"></td>
</tr>
</table>

**Buscar.** El cursor ya está en el buscador: escribe y filtra. Busca también dentro de las
subcarpetas (hasta tres niveles), sin distinguir mayúsculas ni acentos.

**Ver y ordenar.** Arriba a la derecha: orden (**Automático**, **Nombre**, **Fecha de
modificación**, **Fecha de adición**, **Clase**, **Tamaño** y **Carpetas primero**), cuadrícula o
lista, y **Abrir en Finder**. «Automático» ordena Descargas por fecha de adición y lo demás por
nombre. La vista y el orden se recuerdan para todas las carpetas.

**Navegar.** Un clic en una subcarpeta entra en ella; arriba aparece la ruta y un botón para
volver.

**Miniaturas.** Las imágenes, los PDF y los vídeos muestran su contenido real.

| Tecla o gesto | Efecto |
| --- | --- |
| Flechas | Mueven la selección |
| ↩ | Abre el elemento seleccionado (o el primero) |
| Espacio | Vista rápida, con el buscador vacío |
| ⌫ | Vuelve a la carpeta anterior, con el buscador vacío |
| Esc | Borra la búsqueda |
| Clic | Abre el archivo o entra en la carpeta |
| ⌘ clic | Lo muestra en Finder |
| Arrastrar | Saca el elemento a otra app o a Finder |

**Clic derecho en un elemento:** **Abrir** o **Entrar en la carpeta**, **Vista rápida** o **Abrir
en Finder**, **Mostrar en Finder**, **Añadir al Dock**, **Copiar ruta**, **Copiar** y **Trasladar
a la papelera**.

Límites: se muestran hasta 1500 elementos por carpeta y no se listan los archivos ocultos.

## Vistas previas de ventanas

Deja el cursor medio segundo sobre una app con **dos o más ventanas**: aparece una tarjeta con
todas, incluidas las minimizadas y las de otros escritorios (atenuadas), con miniaturas que se
renuevan cada segundo. Con una sola ventana no sale, porque el clic en el icono ya lleva a ella.

- **Clic en una miniatura:** va a esa ventana.
- **Botón × sobre una miniatura:** cierra esa ventana. Solo aparece con el permiso de
  Accesibilidad.

Necesita el permiso **Grabación de pantalla**. La primera vez, myDock lo explica en una tarjeta
con los botones **Permitir…** y **Ahora no**. Las capturas no salen del Mac ni se guardan.

Se activa y desactiva en Ajustes → Comportamiento → Ventanas → **Vistas previas de ventanas**. Ahí
mismo se ve el estado de los dos permisos.

## Ventanas maximizadas y pantalla completa

macOS solo aparta las ventanas para su propio Dock. Con el Dock del sistema oculto, una ventana
maximizada o ajustada a un lado llega hasta el borde inferior y queda detrás de myDock. Para eso
está:

**Reservar el sitio del Dock** (Ajustes → Comportamiento → Ventanas). Las ventanas que llegan hasta
el borde inferior se acortan hasta quedar justo encima de myDock.

- Necesita el permiso **Accesibilidad**.
- Las ventanas que colocas a mano detrás del Dock no se tocan.
- Actúa en la pantalla donde está myDock.
- No actúa con la ocultación automática de myDock activada.

**Pantalla completa** (botón verde). myDock se esconde y vuelve al dejar el cursor un momento en
el borde inferior, igual que el Dock de macOS. No necesita permisos.

## Ocultar el Dock de macOS

Ajustes → Comportamiento → **Ocultar el Dock de macOS**. myDock ocupa entonces su sitio.

- macOS no permite quitar su Dock, así que myDock activa su ocultación automática con una espera
  muy larga: en la práctica no vuelve a asomar.
- Antes de hacerlo guarda tus valores. **Al salir de myDock se restauran solos**, también al
  cerrar sesión o apagar.
- Si desactivas la opción, el Dock de macOS vuelve al momento.
- Al activar o desactivar la opción, el Dock de macOS se reinicia (un parpadeo).

Si lo dejas visible, myDock se coloca justo encima del Dock de macOS.

Si myDock se cerró de golpe y el Dock de macOS no vuelve, mira
[Solución de problemas](solucion-de-problemas.md#el-dock-de-macos-no-vuelve).

## Ocultación automática

Ajustes → Comportamiento → **Ocultar myDock automáticamente**. El Dock se desliza hacia abajo al
alejar el cursor y vuelve al tocar el borde inferior, o al acercar un archivo que estés
arrastrando. **Espera antes de ocultarse** ajusta el tiempo (de 0,1 a 3 segundos).

## Varias pantallas

myDock está en una pantalla cada vez. En Ajustes → Comportamiento → **Pantalla** (solo aparece con
dos o más pantallas):

- **Automática (sigue al cursor):** el Dock se va a la pantalla en cuyo borde inferior dejes el
  cursor un momento, como el de macOS.
- **Una pantalla concreta:** se queda siempre en ella.

## Ajustes

Se abren desde el icono de la barra de menús → **Ajustes de myDock…**

### Apariencia

<img src="images/ajustes-apariencia.png" width="560" alt="Ajustes de apariencia">

Arriba hay una vista previa en vivo.

| Ajuste | Qué hace |
| --- | --- |
| **Temas** | Nativo, Noche, Escarcha, Aurora, Atardecer y Menta. Cambian de una vez el fondo y el estilo de los widgets; no tocan el tamaño ni la forma |
| **Iconos** | Tamaño de los iconos |
| **Magnificación al pasar el cursor** e **Intensidad** | El efecto de lupa y cuánto amplía |
| **Separación entre iconos** | Espacio entre elementos |
| **Posición** | Izquierda, Centro o Derecha del borde inferior |
| **Material** | **Nativo** (el mismo cristal que el Dock de macOS), **Transparente** o **Esmerilado** |
| **Apariencia** | Automático, Claro u Oscuro |
| **Oscurecer** | Oscurece el fondo para ganar contraste |
| **Tinte** e **Intensidad del tinte** | Sin tinte, Grafito, Azul, Violeta, Rosa, Ámbar o Menta |
| **Esquinas** | De cuadradas a cápsula |
| **Separación del borde** | Distancia al borde inferior. Se aplica con el Dock de macOS oculto |
| **Actualizar el fondo en tiempo real** | Mantiene al día el cristal. Ver la nota de abajo |
| **Estilo de los widgets** | **Vívido** (cada uno con su color) o **Cristal** (fundidos con el Dock) |
| **Mostrar el nombre al pasar el cursor** | La etiqueta sobre cada icono |
| **Indicador en las apps abiertas** y **Forma del indicador** | Punto, Raya o Brillo |
| **Globos de avisos en las apps** | Los mensajes sin leer, como en el Dock de macOS |

**Restablecer**, junto a «Fondo», devuelve el fondo a sus valores iniciales.

| | |
| ---: | --- |
| **Nativo** | <img src="images/tema-native.png" alt="Tema Nativo" width="100%"> |
| **Noche** | <img src="images/tema-night.png" alt="Tema Noche" width="100%"> |
| **Escarcha** | <img src="images/tema-frost.png" alt="Tema Escarcha" width="100%"> |
| **Aurora** | <img src="images/tema-aurora.png" alt="Tema Aurora" width="100%"> |
| **Atardecer** | <img src="images/tema-sunset.png" alt="Tema Atardecer" width="100%"> |
| **Menta** | <img src="images/tema-mint.png" alt="Tema Menta" width="100%"> |

> [!NOTE]
> Desde macOS 26.2, el cristal de una ventana quieta se queda con una imagen antigua de lo que
> tiene detrás. «Actualizar el fondo en tiempo real» lo refresca mientras usas el Mac. Si prefieres
> gastar menos, desactívalo: el fondo se pone al día cuando el Dock cambia, por ejemplo al pasar el
> cursor por él.

### Widgets

La galería, con buscador y filtro por familia. Ver [Widgets](widgets.md).

### Comportamiento

<img src="images/ajustes-comportamiento.png" width="560" alt="Ajustes de comportamiento">

| Sección | Ajustes |
| --- | --- |
| **General** | Ocultar el Dock de macOS · Ocultar myDock automáticamente · Pantalla · Abrir myDock al iniciar sesión |
| **Ventanas** | Vistas previas de ventanas · Reservar el sitio del Dock · estado de los permisos |
| **Contenido** | Mostrar Finder · Mostrar Papelera · Mostrar apps abiertas que no están fijadas · Rebote al abrir una app |
| **Datos** | Volver a importar las apps del Dock de macOS · Copia de seguridad · Salir |

**Volver a importar** sustituye las apps y carpetas fijadas por las del Dock de macOS. Tus widgets
se conservan; los espaciadores, no.

**Abrir myDock al iniciar sesión** necesita que myDock esté en la carpeta Aplicaciones.

### Acerca de

La versión y unos cuantos trucos.

## Copia de seguridad

Ajustes → Comportamiento → Datos → **Exportar…** guarda todo tu Dock (apps, widgets y ajustes) en
un archivo `myDock.json`. **Importar…** lo carga, en este Mac o en otro.

Al importar:

- Se sustituye todo tu Dock por el de la copia.
- Las apps y archivos que no existan en ese Mac se descartan.
- «Ocultar el Dock de macOS» se queda como estaba en ese Mac.
- No viajan las imágenes del widget Foto, el inicio de sesión ni las preferencias de vista de las
  carpetas.

La configuración vive en `~/Library/Application Support/myDock/config.json`, con el mismo formato
que la copia.

> [!TIP]
> Exporta una copia antes de actualizar. Si myDock no consigue leer `config.json` (por ejemplo, un
> archivo dañado o editado a mano), arranca con el Dock inicial y lo sobrescribe.
