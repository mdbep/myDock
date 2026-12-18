# Widgets

Los 22 widgets de myDock: qué enseña cada uno, en qué tamaños, qué se puede configurar y de dónde
salen los datos.

[← Volver al README](../README.md)

- [Cómo funcionan](#cómo-funcionan)
- [Tiempo y agenda](#tiempo-y-agenda): [Reloj](#reloj) · [Reloj mundial](#reloj-mundial) · [Calendario](#calendario) · [Agenda](#agenda) · [Cuenta atrás](#cuenta-atrás) · [Temporizador](#temporizador)
- [Datos en vivo](#datos-en-vivo): [Cripto](#cripto) · [Bolsa](#bolsa) · [Divisas](#divisas) · [Tiempo](#tiempo) · [Uso de Claude](#uso-de-claude)
- [Sistema](#sistema): [Sistema](#sistema-cpu-y-memoria) · [Red](#red) · [Disco](#disco) · [Batería](#batería) · [Sonido](#sonido) · [Cafeína](#cafeína)
- [Herramientas](#herramientas): [Reproduciendo](#reproduciendo) · [Nota](#nota) · [Portapapeles](#portapapeles) · [Acción rápida](#acción-rápida) · [Foto](#foto)
- [Resumen](#resumen)

## Cómo funcionan

**Añadir.** Clic derecho en un hueco del Dock → **Añadir widget**, o desde la galería (icono de
myDock en la barra de menús → **Galería de widgets…**). En la galería puedes buscar, filtrar por
familia, pulsar **Añadir** o arrastrar la tarjeta al sitio del Dock que quieras.

<img src="images/ajustes-widgets.png" width="560" alt="Galería de widgets">

**Tamaños.** Cada widget ocupa de uno a cuatro huecos: **Compacto**, **Mediano**, **Ancho** y
**Extra ancho**. No todos tienen los cuatro. Se cambia con clic derecho → **Tamaño**, o desde el
panel del widget (**Tamaño en el Dock**).

<img src="images/tamanos-tiempo.png" width="640" alt="El widget Tiempo en sus cuatro tamaños">

**Un clic abre el panel.** Ahí están el detalle, las opciones y la papelera para quitarlo. Hay tres
excepciones: **Cafeína** se activa o desactiva con el clic, **Acción rápida** ejecuta su acción (si
aún no la has configurado, abre el panel), y **Cripto**, **Bolsa** y **Divisas** además de abrir el
panel piden el precio en ese momento.

**Clic derecho.** Todos tienen **Configurar…**, **Duplicar**, **Tamaño** y **Quitar widget**.
Algunos añaden acciones rápidas arriba (por ejemplo, **Empezar** en el Temporizador).

**Estilo.** En Ajustes → Apariencia → **Estilo de los widgets** eliges entre **Vívido** (cada
widget con su color, como un icono más) y **Cristal** (se funden con el Dock).

**Actualización.** Un widget solo se actualiza mientras está a la vista: en el Dock, en su panel o
en la galería.

## Tiempo y agenda

<img src="images/widgets-tiempo.png" alt="Reloj digital, Reloj analógico, Reloj mundial, Calendario, Cuenta atrás y Temporizador" width="100%">

### Reloj

La hora en grande, digital o analógica.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho, Extra ancho |
| Enseña | Compacto: hora y minutos. Mediano: hora y fecha corta. Ancho: día de la semana y fecha completa. Extra ancho: además, número de semana y día del año |
| Opciones | **Formato de 24 horas**, **Mostrar segundos**, **Esfera analógica** |
| Datos | El reloj del Mac |

### Reloj mundial

La hora en varias ciudades a la vez.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano, Ancho (por defecto), Extra ancho |
| Enseña | Tantas ciudades como huecos ocupa: una en compacto, cuatro en extra ancho. Cada una con un sol o una luna según sea de día o de noche allí |
| Opciones | **Añadir ciudad** (38 ciudades, hasta cuatro), quitar ciudades, **24 h**. El panel indica la diferencia horaria de cada una |
| Por defecto | Nueva York, Londres y Tokio |
| Datos | Las zonas horarias del sistema |

### Calendario

El día de hoy y la semana, de un vistazo.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano, Ancho |
| Enseña | Compacto: día de la semana y número. Mediano: además, el mes y una tira de la semana con hoy marcado. Ancho: la semana con sus letras y números |
| Panel | El mes completo y el botón **Abrir Calendario** |
| Datos | La fecha del sistema. No lee tus eventos, así que no pide permiso |

### Agenda

Tus próximos eventos del calendario.

| | |
| --- | --- |
| Tamaños | Mediano, Ancho (por defecto), Extra ancho |
| Enseña | Mediano: el próximo evento. Ancho y Extra ancho: los dos próximos |
| Panel | Hasta siete eventos de las próximas dos semanas, con hora y lugar, y **Abrir Calendario** |
| Datos | Los calendarios del sistema (todos). Se actualiza cada dos minutos y cuando cambia un evento |
| Permiso | **Calendario.** Pulsa el widget → **Conectar calendario**. Solo lee los eventos y no salen del Mac |

### Cuenta atrás

Los días que faltan para una fecha.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | El número y la unidad (días, horas o minutos). Mediano añade el título y Ancho, la fecha completa. Si la fecha ya pasó, cuenta el tiempo transcurrido |
| Opciones | Título, **Fecha** (día y hora) y los atajos **Año nuevo**, **Navidad** y **En 30 días** |
| Por defecto | Año nuevo |

### Temporizador

Pomodoro y cuentas regresivas con un clic.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | Compacto: anillo de progreso y tiempo. Mediano: tiempo, barra y botón de empezar o pausar. Ancho: además, botón de reiniciar |
| Opciones | **Duración**: 5, 10, 15, 25, 45 o 60 minutos, o cualquier valor de 1 a 600 |
| Clic derecho | **Empezar** / **Pausar**, **Reiniciar** |
| Al terminar | Suena un aviso |
| Ten en cuenta | El temporizador en marcha se pierde al salir de myDock |

## Datos en vivo

<img src="images/widgets-datos.png" alt="Cripto, Bolsa, Divisas, Tiempo y Uso de Claude" width="100%">

Cripto, Bolsa y Divisas se actualizan solos cada minuto y al momento con un clic en el widget o
con **Actualizar** en su panel, que indica hace cuánto se actualizaron.

### Cripto

Precio en vivo de Bitcoin o cualquier cripto.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho, Extra ancho |
| Enseña | Compacto: símbolo, precio abreviado y variación. Mediano y Ancho: precio completo y gráfica. Extra ancho: además, máximo y mínimo |
| Opciones | Accesos a BTC, ETH, SOL, XRP, ADA y DOGE; **Buscar otra moneda…** (cualquiera de CoinGecko); **Divisa**: EUR, USD o GBP |
| Por defecto | Bitcoin en euros |
| Datos | CoinGecko aporta el nombre, la variación de 24 horas y la gráfica de las últimas 36 horas. Su precio gratuito va uno o dos minutos por detrás, así que el precio que se muestra es el de Yahoo Finance. Si CoinGecko limita las peticiones, todo sale de Yahoo Finance |

<img src="images/detalle-cripto.png" width="420" alt="Panel del widget Cripto">

### Bolsa

Cotización de una acción o índice.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho, Extra ancho |
| Enseña | Lo mismo que Cripto: símbolo, precio, variación y gráfica de la sesión |
| Opciones | Accesos a AAPL, NVDA, TSLA, MSFT, S&P 500 e IBEX 35; **Buscar empresa o símbolo…** |
| Por defecto | AAPL |
| Datos | Yahoo Finance, sesión de hoy. La variación es respecto al cierre anterior y la divisa, la del mercado del valor |

### Divisas

Tipo de cambio entre dos monedas.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | El par (por ejemplo, EUR/USD), el tipo de cambio, la variación y la gráfica |
| Opciones | Dos monedas a elegir entre 16, botón para invertirlas y una calculadora (**Cantidad**) |
| Por defecto | Euro a dólar |
| Datos | Yahoo Finance. Es el tipo de mercado: tu banco puede aplicar otro |

### Tiempo

Temperatura y previsión de tu ciudad.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho, Extra ancho |
| Enseña | Compacto: icono y temperatura. Mediano: máxima, mínima y ciudad. Ancho: además, el estado del cielo. Extra ancho: además, los tres días siguientes |
| Panel | Previsión de cinco días |
| Opciones | **Unidades** (°C o °F) y **Cambiar de ciudad…** |
| Por defecto | La ciudad se deduce de la zona horaria del Mac (por ejemplo, Madrid si es «Europa/Madrid»). No usa tu ubicación ni pide ese permiso |
| Datos | Open-Meteo, cada 15 minutos |

<img src="images/detalle-tiempo.png" width="420" alt="Panel del widget Tiempo">

### Uso de Claude

Tokens gastados en Claude Code y cuándo se reinicia tu ventana de cinco horas.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano, Ancho (por defecto), Extra ancho |
| Enseña | Compacto: anillo con el tiempo que queda o el porcentaje libre. Mediano: tokens de la ventana y cuándo se reinicia. Ancho: además, los tokens y el coste de hoy. Extra ancho: además, la gráfica de 24 horas |
| Panel | Respuestas de la ventana, uso de hoy y de los últimos siete días, modelo más usado y gráfica de 24 horas |
| Opciones | **Tope por ventana**, en millones de tokens. Con tope, el widget enseña el porcentaje libre; sin él, el tiempo |
| Datos | Suma en tu Mac los tokens de los registros de Claude Code (`~/.claude/projects` y `~/.config/claude/projects`, últimos ocho días). No usa la red ni credenciales. Cada minuto |

> [!NOTE]
> Anthropic no publica la cuota restante de una suscripción, así que el porcentaje libre se calcula
> contra el tope que eliges tú. El coste es el equivalente a precios de API, calculado con una
> tabla orientativa incluida en la app: no es tu factura.

<img src="images/tamanos-claude.png" width="640" alt="El widget Uso de Claude en sus cuatro tamaños">

<img src="images/detalle-claude.png" width="380" alt="Panel del widget Uso de Claude">

Las cifras de estas dos imágenes son datos de demostración.

## Sistema

<img src="images/widgets-sistema.png" alt="Sistema, Red, Disco, Batería, Sonido y Cafeína" width="80%">

### Sistema (CPU y memoria)

Uso de CPU y memoria en tiempo real.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | Compacto: anillo de CPU. Mediano: barras de CPU y RAM. Ancho: además, la gráfica de CPU del último minuto |
| Panel | Procesador, memoria en uso y **Abrir Monitor de Actividad** |
| Datos | Estadísticas del sistema, cada dos segundos |

### Red

Velocidad de bajada y subida ahora mismo.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | Bajada y subida. Ancho añade la gráfica de descarga |
| Panel | Descarga, subida, gráfica del último minuto y **Ajustes de red** |
| Datos | Suma Wi-Fi y Ethernet, cada dos segundos. No cuenta el tráfico de VPN ni el interno |

### Disco

Espacio libre en tu Mac.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano |
| Enseña | Anillo con los GB libres; Mediano añade la capacidad total. El anillo se pone amarillo por encima del 75 % de uso y rojo por encima del 90 % |
| Panel | Libre, usado, capacidad y **Gestionar almacenamiento** |
| Datos | El disco de arranque, como mucho una vez por minuto |

### Batería

Nivel, estado de carga y tiempo restante.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano, Ancho |
| Enseña | Compacto: anillo con el porcentaje. Mediano: además, el estado (cargando, conectado, en batería). Ancho: además, el tiempo restante |
| Panel | Porcentaje, estado, tiempo restante y **Ajustes de batería** |
| Sin batería | En un Mac de sobremesa enseña un enchufe |

### Sonido

Volumen y silencio sin salir del Dock.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | Compacto: anillo con el volumen. Mediano y Ancho: botón de silencio y una barra que se arrastra para cambiar el volumen sin abrir nada |
| Panel | Silencio, control de volumen, nombre de la salida de audio y **Ajustes de sonido** |
| Clic derecho | **Silenciar** / **Activar sonido** |
| Ten en cuenta | Algunas salidas (ciertos monitores y dispositivos HDMI) no dejan ajustar el volumen desde el Mac |

### Cafeína

Evita que el Mac se duerma con un clic.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano |
| Clic | Lo activa o lo desactiva directamente |
| Enseña | Una taza, llena y naranja cuando está activo. Mediano añade desde hace cuánto |
| Efecto | Mientras está activo, la pantalla no se apaga sola |
| Ten en cuenta | Se desactiva al salir de myDock. Si tienes varios widgets Cafeína, comparten el mismo estado |

## Herramientas

<img src="images/widgets-herramientas.png" alt="Reproduciendo, Nota y Acción rápida" width="50%">

### Reproduciendo

Carátula y controles de Spotify y Música.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano, Ancho (por defecto), Extra ancho |
| Enseña | Compacto: carátula. Mediano: además, pausa y siguiente. Ancho: además, título y artista. Extra ancho: además, anterior. El fondo toma el color de la carátula |
| Panel | Carátula, título, artista, álbum, controles y **Abrir Spotify** o **Abrir Música** |
| Clic derecho | **Reproducir / Pausar**, **Siguiente** |
| Compatible con | Spotify y Música de Apple. macOS ya no deja a otras apps leer lo que suena en el resto |
| Permiso | **Automatización**, la primera vez que usas los controles. Sin él, el widget sigue enseñando lo que suena, pero los botones no actúan |
| Datos | La canción llega por avisos del sistema. La carátula se busca en Spotify (oEmbed) o en iTunes Search |

<img src="images/detalle-musica.png" width="420" alt="Panel del widget Reproduciendo">

### Nota

Un pósit siempre a la vista.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho, Extra ancho |
| Opciones | El texto y seis colores: amarillo, rosa, azul, verde, violeta y oscuro. Botón para copiar la nota |
| Clic derecho | **Copiar nota** |
| Ten en cuenta | El texto se guarda sin cifrar en el archivo de configuración. No apuntes contraseñas |

### Portapapeles

Historial de lo último que has copiado.

| | |
| --- | --- |
| Tamaños | Compacto, Mediano (por defecto), Ancho |
| Enseña | Compacto: cuántos elementos hay. Mediano y Ancho: el último texto copiado |
| Panel | El historial. Un clic en una entrada la vuelve a copiar; también puedes borrar una o todas |
| Clic derecho | **Borrar historial** |
| Qué guarda | Solo texto, hasta 30 entradas, y solo en memoria: se borra al salir de myDock. Ignora lo que los gestores de contraseñas marcan como confidencial |
| Ten en cuenta | Solo registra lo que copias mientras el widget está en el Dock |

### Acción rápida

Lanza un atajo de Atajos, una web o una carpeta.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano |
| Clic | Ejecuta la acción. Si aún no está configurada, abre el panel |
| Tipos | **Atajo** (uno de la app Atajos), **Web** (una dirección; también `mailto:`) o **Archivo o app** (cualquier archivo, carpeta o app) |
| Opciones | Nombre, icono (24 a elegir), color (8) y botón **Probar** |
| Clic derecho | **Ejecutar**. Para volver al panel: **Configurar…** |

### Foto

Tu imagen favorita, enmarcada en el Dock.

| | |
| --- | --- |
| Tamaños | Compacto (por defecto), Mediano, Ancho |
| Opciones | **Elegir foto…** y **Quitar** |
| Ten en cuenta | myDock guarda su propia copia de la imagen, así que puedes mover o borrar el original. La copia de seguridad de myDock no incluye las fotos |

## Resumen

| Widget | Familia | Tamaños | Por defecto | Red | Permiso |
| --- | --- | :---: | --- | --- | --- |
| Reloj | Tiempo y agenda | 1–4 | Mediano | — | — |
| Reloj mundial | Tiempo y agenda | 1–4 | Ancho | — | — |
| Calendario | Tiempo y agenda | 1–3 | Compacto | — | — |
| Agenda | Tiempo y agenda | 2–4 | Ancho | — | Calendario |
| Cuenta atrás | Tiempo y agenda | 1–3 | Mediano | — | — |
| Temporizador | Tiempo y agenda | 1–3 | Mediano | — | — |
| Cripto | Datos en vivo | 1–4 | Mediano | CoinGecko, Yahoo Finance | — |
| Bolsa | Datos en vivo | 1–4 | Mediano | Yahoo Finance | — |
| Divisas | Datos en vivo | 1–3 | Mediano | Yahoo Finance | — |
| Tiempo | Datos en vivo | 1–4 | Mediano | Open-Meteo | — |
| Uso de Claude | Datos en vivo | 1–4 | Ancho | — | — |
| Sistema | Sistema | 1–3 | Mediano | — | — |
| Red | Sistema | 1–3 | Mediano | — | — |
| Disco | Sistema | 1–2 | Compacto | — | — |
| Batería | Sistema | 1–3 | Compacto | — | — |
| Sonido | Sistema | 1–3 | Mediano | — | — |
| Cafeína | Sistema | 1–2 | Compacto | — | — |
| Reproduciendo | Herramientas | 1–4 | Ancho | Spotify, iTunes (carátulas) | Automatización |
| Nota | Herramientas | 1–4 | Mediano | — | — |
| Portapapeles | Herramientas | 1–3 | Mediano | — | — |
| Acción rápida | Herramientas | 1–2 | Compacto | — | — |
| Foto | Herramientas | 1–3 | Compacto | — | — |

Qué se envía exactamente a cada servicio está en [Permisos y privacidad](permisos-y-privacidad.md#qué-sale-a-la-red).
