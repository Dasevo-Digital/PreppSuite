# Información sobre privacidad de PreppSuite

Fecha: 28 de diciembre de 2026

Esta información se aplica a PreppSuite en iPhone y iPad, Android, macOS, Windows y Linux. Describe qué guarda la app en el dispositivo, a qué servicios consulta y cuándo, y qué averiguan esos servicios. La versión alemana es la que prevalece.

## Resumen

- PreppSuite no necesita cuenta y no hay ningún servidor del proyecto. La app no envía datos a quien la ofrece.
- El hogar, las provisiones, los documentos, las tarjetas de emergencia, tus lugares y los ajustes se quedan en el dispositivo, cifrados allí donde el sistema ofrece un almacén de claves. Solo salen de él mediante una copia de seguridad, una carpeta compartida, una transferencia o algo que compartes tú.
- Sin publicidad, sin medición de uso, sin servicios de análisis ni de seguimiento, sin informes automáticos de fallos y sin servicios push.
- Para avisos, mediciones, mapas, búsquedas y descargas, la app consulta servicios públicos directamente desde el dispositivo. Cada uno de estos proveedores conoce la dirección IP, la hora y lo que se consulta. Qué es en cada caso se indica más abajo.
- Tu posición solo sale redondeada, a un kilómetro aproximadamente. La excepción es la comprobación de lluvias torrenciales e inundaciones: consulta exactamente el punto que compruebas.

## Responsable

El responsable es quien publica esta edición de la app. Nombre, dirección postal y correo electrónico figuran en la política de privacidad de la ficha en la App Store o en Google Play y, para los paquetes de descarga, en la página de la que procede el paquete. Si esta edición de la app conoce la dirección de esa política, «Versión en línea» lleva allí desde la app.

El responsable no recibe datos personales a través de la app. El dispositivo consulta directamente los servicios indicados más abajo. Lo que sus operadores hacen con las consultas, por ejemplo cuánto tiempo guardan los registros, es responsabilidad suya y se rige por sus propias políticas de privacidad.

## Datos en el dispositivo

La app guarda lo que introduces: hogar y personas, tarjetas de emergencia con datos de salud como grupo sanguíneo, alergias y medicamentos, provisiones y enseres con fotos y precios, documentos y plazos, listas de control, plan de crisis, contactos para la señal de vida, aparatos propios en un apagón con su duración y el siguiente paso acordado, tus lugares y puntos de encuentro, y los ajustes. A ello se suman mapas, archivos de conocimiento, paquetes de idioma y vídeos descargados, y cachés de datos públicos: avisos, mediciones y resultados de búsqueda.

**Cifrado.** Las bases de datos de la app están cifradas con ChaCha20-Poly1305. Las bases de datos de versiones anteriores que aún usan AES-256-CBC se convierten una vez al arrancar. Las fotos de provisiones y enseres y los ajustes privados (perfil del hogar, regiones de aviso, tus lugares, plan de crisis, contactos, aparatos propios en un apagón, la clave de la carpeta compartida) se guardan sellados con AES-256-GCM. La clave está en el almacén de claves del sistema operativo. Las instalaciones nuevas cifran desde el principio; las anteriores se cambian tras una copia de seguridad, en la tarjeta «Cifrado local» de los ajustes. Esto protege los archivos en reposo, no frente a alguien que tiene el dispositivo desbloqueado en la mano. Para eso está el bloqueo de la app.

**Lo que queda sin cifrar.** Sin clave, la base de datos, las fotos y los ajustes privados se guardan en texto claro: en la edición portátil en una memoria USB, porque una clave en el llavero de un solo ordenador no viajaría con ella, en dispositivos sin un almacén de claves utilizable y en una instalación que espera ser recuperada. Siempre sin cifrar están el idioma, el esquema de colores y los interruptores de notificaciones, las cachés de datos públicos, y los mapas, los archivos de conocimiento y los puntos de emergencia del mapa sin conexión, porque son datos públicos. En macOS, solo los paquetes firmados a partir de la versión 3.0.3 guardan una clave en el llavero. Una instalación anterior que aún no está cifrada lo indica en la tarjeta «Cifrado local» y se cambia allí.

**Copias en el dispositivo.** Una vez al día la app hace una copia de la base de datos del hogar en su propia carpeta, cifrada como la base de datos misma; se conservan las siete últimas. El widget de la pantalla de inicio solo recibe los dos semáforos del resumen y la hora de la última consulta. El registro de errores (como máximo 64 KB, las entradas más antiguas se descartan) contiene errores y el lugar del programa donde ocurrieron, pero ningún dato del hogar. Solo sale del dispositivo si lo copias o lo compartes tú.

**Copias de seguridad.** Una copia de seguridad es un archivo que creas y guardas tú. El hogar, los ajustes, las fotos y tus documentos van cifrados en ella con una frase de contraseña que eliges tú. Los mapas y los archivos de conocimiento van en texto claro, porque son datos públicos; cuáles son solo figura en la parte cifrada. La copia de seguridad en la nube de Android está desactivada para la app. En iOS, las bases de datos, las fotos y las descargas grandes quedan excluidas de la copia de seguridad del dispositivo.

**Carpeta compartida.** Si conectas dispositivos mediante una carpeta compartida, por ejemplo con Nextcloud, Syncthing, iCloud Drive o Dropbox, cada dispositivo escribe sus datos como un archivo en esa carpeta. Una carpeta cifrada sella esos archivos con una clave derivada de una frase de contraseña común (Argon2id, AES-256-GCM); un hogar con el cifrado local activado crea las carpetas nuevas ya cifradas. Solo a una carpeta cifrada van también las fotos de provisiones y enseres, cada una sellada por separado y con un nombre que no revela qué imagen es. Lo mismo vale para los datos de salud: las tarjetas de emergencia y los medicamentos que alguien toma (con cantidad diaria, persona asignada o recordatorio de receta). Y también para dos lugares exactos: el resultado de la comprobación de lluvias torrenciales e inundaciones, con sus coordenadas y su dirección, y el lugar para la luz del día. Una carpeta sin cifrar no recibe nada de esto; se queda en los dispositivos hasta que la carpeta esté cifrada, y lo que una versión anterior de la app todavía escriba ahí no se incorpora. Una carpeta sin cifrar la puede leer su proveedor. El servicio que hay detrás de la carpeta no lo gestiona PreppSuite; puede guardar datos de conexión y los archivos, y por el número y el tamaño de los archivos de fotos se puede deducir aproximadamente cuántas fotos tiene un hogar. La frase de contraseña debe llegar a todos los dispositivos por una vía separada y segura. Tus lugares, las coordenadas de los puntos de encuentro y la lista de aparatos propios en un apagón no pasan por la carpeta.

**Transferir sin red.** Esta transferencia conecta dos dispositivos en la misma red local o mediante una serie de códigos QR. En la red local, el dispositivo que envía se anuncia con un mensaje breve y anónimo; el código QR de la pantalla contiene la dirección y la clave, y el hogar pasa cifrado directamente de un dispositivo a otro. En una red ajena o compartida, protege el código de miradas ajenas y termina la transferencia después.

**Compartir, imprimir, mensajes.** Los PDF, las tarjetas de emergencia, las ofertas al vecindario y el registro de errores se generan en el dispositivo. Solo van adonde los envías tú mediante el diálogo de compartir, el de impresión o el portapapeles. Una señal de vida se prepara en la app de SMS del teléfono y solo se envía cuando pulsas enviar; solo contiene la posición si la añades. Las llamadas de emergencia las marca la app de teléfono. La app pide la dirección y la fecha de nacimiento para las tarjetas de la cartera y la chaqueta solo al imprimir; figuran en el papel y no se guardan.

## Conexiones de red

Todas las consultas van por HTTPS directamente desde el dispositivo al servicio correspondiente. Cada proveedor conoce la dirección IP, la hora y lo que se consulta y, en el agente de usuario, el nombre y la versión de la app con la dirección de su código fuente (`PreppSuite/<versión> (+https://github.com/Dasevo-Digital/PreppSuite)`). Ese nombre es el mismo en todos los dispositivos con la misma versión y no dice nada del dispositivo ni de la persona. Lo que se envía además de la dirección IP se indica en cada servicio.

### Sin que hagas nada

**Avisos.** Al arrancar, cada 15 minutos mientras la app está abierta y cuando lo pides con el botón de actualizar, la app consulta a la Oficina Federal de Protección Civil y Asistencia en Catástrofes de Alemania (`warnung.bund.de`) y a MeteoAlarm (`feeds.meteoalarm.org`). En Android ocurre además en segundo plano mediante WorkManager, como mucho cada 15 minutos; en iOS, en la actualización en segundo plano, cuando el sistema lo permite. Los ordenadores con macOS, Windows o Linux solo consultan mientras la app está en marcha. La BBK recibe consultas de las listas de avisos de todo el país, las claves de distrito de tu región y de las regiones adicionales elegidas, y los identificadores de los avisos cuyo texto descarga la app. Las claves de distrito muestran por qué distritos se interesa alguien. MeteoAlarm solo recibe el país. En Suecia, la app consulta además a Krisinformation.se (`api.krisinformation.se`) por los avisos a la población (VMA), siempre para todo el país; el servicio no sabe qué provincia has elegido.

**Puntos para el mapa sin conexión.** Cuando se empieza a usar un mapa sin conexión, la app descarga una vez todos los desfibriladores y puntos de emergencia de su zona, y de nuevo cada 60 días. Para ello, el recuadro del mapa va a QLever, de la Universidad de Friburgo (`qlever.dev`), y como alternativa a Overpass (ver más abajo): la zona del mapa, no tu posición. Los puntos se borran cuando ya no hay ningún mapa sin conexión elegido o lo sustituye otro.

### Al abrir una pantalla

**Mapa en línea.** Sin mapa sin conexión, o si se ha elegido el mapa en línea, el mapa carga las partes que muestra como teselas de OpenFreeMap (`tiles.openfreemap.org`). El proveedor ve qué zonas se miran y con qué ampliación.

**Previsión del servicio meteorológico.** Si hay una región alemana configurada, la pestaña de avisos descarga al abrirse, como mucho una vez por hora, la previsión escrita para ese estado federado del Servicio Meteorológico Alemán (`opendata.dwd.de`). Se envía el nombre del estado federado, en Baviera su mitad norte o sur. El último texto queda cifrado en el dispositivo, para el día sin red.

**Mediciones.** Las páginas de niveles de agua, peligro de incendio forestal, calidad del aire, radiactividad y autopistas consultan al abrirse el valor de la estación o el tramo elegido, y al elegirlo también la lista de estaciones: la Administración Federal de Vías Navegables (`www.pegelonline.wsv.de`), el Servicio Meteorológico Alemán (`opendata.dwd.de`), la Agencia Federal de Medio Ambiente (`luftdaten.umweltbundesamt.de`), la Oficina Federal de Protección Radiológica (`www.imis.bfs.de`) y Autobahn GmbH (`verkehr.autobahn.de`). Se envía el identificador de la estación o el número de la autopista, no la posición. La estación la eliges tú de la lista.

**Biblioteca de conocimiento.** La lista de archivos de Kiwix y sus imágenes de portada vienen de `opds.library.kiwix.org`; se envían el idioma y el término de búsqueda.

**Traductor.** Si faltan paquetes de idioma, la app pide a Mozilla la lista de modelos de traducción (`firefox.settings.services.mozilla.com`). No se envía nada más que la propia consulta.

### Cuando lo pides expresamente

**Búsqueda de lugares.** Un lugar o un código postal que escribes va a Nominatim, de OpenStreetMap (`nominatim.openstreetmap.org`). Cuando la app debe determinar el estado federado de tu posición o de un punto comprobado, envía a Nominatim las coordenadas redondeadas a dos decimales, es decir, a un kilómetro aproximadamente.

**Refugios.** La búsqueda de refugios consulta a Overpass (`overpass-api.de`, `overpass.private.coffee`, `overpass.kumi.systems`) y a WWBOTA (`api.wwbota.org`) sobre una zona de búsqueda. Su centro se coloca antes en una cuadrícula de 0,01 grados, unos 1,1 por 0,7 kilómetros, de modo que la consulta revela la cuadrícula y no la posición. Los resultados de hasta diez zonas de búsqueda se quedan una semana en el dispositivo.

**Desfibriladores y puntos de emergencia.** La búsqueda de desfibriladores, pozos de emergencia, puntos de ayuda y sirenas consulta primero `overpass-api.de`, después QLever (`qlever.dev`) y después los otros dos servidores de Overpass, siempre con un círculo alrededor del mismo punto de la cuadrícula. La última búsqueda se queda cifrada en el dispositivo, para el día sin red. Con mapa sin conexión, la búsqueda pregunta igualmente por el estado actual y muestra los puntos guardados mientras no llega respuesta.

**Registros oficiales.** La app solo descarga los puntos de encuentro de emergencia de Suiza (`data.geo.admin.ch`, portal federal de geodatos) y los refugios públicos de Noruega (`data-api.dsb.no`, Dirección Noruega de Protección Civil) cuando tocas «Descargar registro» o «Descargar de nuevo» en los puntos de emergencia o en los refugios. Siempre se pide el país entero, nunca un lugar. El registro se queda sin cifrar en el dispositivo hasta que lo quitas allí: es una lista pública y no dice nada de lo que buscas.

**Lluvias torrenciales e inundaciones.** Esta comprobación envía las coordenadas exactas del punto comprobado, tu posición o una dirección que introduces, porque los mapas de peligro se refieren a parcelas concretas. Van a la Agencia Federal de Cartografía y Geodesia (`sgx.geodatenzentrum.de`, el punto y 16 puntos en un radio de 25 metros), en Baja Sajonia, Baviera y Renania del Norte-Westfalia al propio estado (`www.umweltkarten-niedersachsen.de`, `www.lfu.bayern.de`, `www.wms.nrw.de`), y en los demás estados y como alternativa al Instituto Federal de Hidrología (`geoportal.bafg.de`). La app guarda el resultado en el dispositivo. A los demás dispositivos del hogar solo llega mediante una carpeta compartida cifrada, con «Transferir sin red» o con una copia de seguridad.

**Descarga de mapas.** Un mapa sin conexión se descarga de OpenFreeMap (`tiles.openfreemap.org`) o, si introduces una clave propia, de MapTiler (`api.maptiler.com`). El proveedor ve la zona elegida y, en el User-Agent, el nombre y la versión de la app con la dirección de su código fuente, como piden las condiciones de OpenFreeMap; MapTiler recibe además la clave.

**Archivos de conocimiento.** Un archivo ZIM viene del servidor de descargas de Kiwix (`download.kiwix.org`), que redirige a un servidor espejo cercano. Ambos ven qué archivo se descarga. Después, la app muestra los artículos mediante un servidor auxiliar al que solo se puede acceder desde el propio dispositivo (`127.0.0.1`). Para ello no carga contenidos ni scripts de la red; un enlace que sale de un archivo solo se abre en el navegador al pulsarlo. Qué artículos ha leído alguien no debe quedarse en el dispositivo: el componente de navegador del sistema que muestra un artículo no puede guardarlo. En Windows lleva aun así un historial propio; la app borra esa carpeta en cada inicio. Lo que dejaron ahí versiones anteriores se borra una vez después de la actualización, y también con «Eliminar el hogar y los datos locales». En Linux, la app dibuja los artículos por sí misma desde la versión 3.0.4 y no guarda nada de ellos; lo que el componente de navegador guardó allí antes no se borra.

**Paquetes de idioma.** Los modelos del traductor vienen de Mozilla (`firefox-settings-attachments.cdn.mozilla.net` o el servidor que indica la lista de Mozilla). Después, la traducción se hace en el dispositivo. En Android, para leer texto en fotos en otros idiomas, la app descarga sus datos de reconocimiento de GitHub (`raw.githubusercontent.com`).

**Búsqueda de productos.** Un código de barras escaneado o escrito va a Open Food Facts (`world.openfoodfacts.org`). Las cantidades y otros datos del hogar no se envían.

**Vídeos de primeros auxilios.** Un paquete de vídeos viene de la dirección que introduces tú, o de un archivo. El operador de esa dirección ve qué archivos se descargan.

**Enlaces.** Algunos botones abren una página web en el navegador o un lugar en la app de mapas del sistema: la fuente de un aviso (`warnung.bund.de`, `meteoalarm.org`, `krisinformation.se`), fuera de Alemania, el servicio oficial de avisos del país (`warnungen.at-alert.at`, `be-alert.be`, `alert.swiss`, `brs.dk`, `proteccioncivil.es`, `112.fi`, `fr-alert.gouv.fr`, `gov.uk`, `it-alert.gov.it`, `lu-alert.lu`, `nl-alert.nl`, `nodvarsel.no`, `prociv.gov.pt`, `krisinformation.se`), OpenStreetMap (`www.openstreetmap.org`), Apple Mapas (`maps.apple.com`), las emisoras públicas (`ndr.de`, `wdr.de`, `br.de`, `swr.de`, `hr.de`, `mdr.de`, `rbb-online.de`, `sr.de`, `radiobremen.de`, `deutschlandfunk.de`), la Agencia Federal de Redes (`bundesnetzagentur.de`), el club de radioaficionados DARC (`darc.de`), el Consejo Europeo de Resucitación (`erc.edu`), el portal federal de previsión alimentaria (`ernaehrungsvorsorge.de`) y el directorio de municipios de las oficinas estadísticas de la Federación y de los estados federados (`statistikportal.de`). En el caso de un desfibrilador o un punto de emergencia se envía su posición, no la tuya. Desde que se abren, rigen las condiciones del navegador, de la app de mapas y de la página web.

### Servicios fuera de la UE

Los servicios de las autoridades alemanas están en Alemania; los de los dos registros oficiales, en Suiza y Noruega. Mozilla y GitHub son empresas de EE. UU., MapTiler tiene su sede en Suiza y los servidores espejo de Kiwix están en distintos países. Otros proveedores también pueden usar redes de distribución fuera de la UE. Estos servicios solo reciben lo que necesita la consulta correspondiente.

## Permisos

- **Ubicación**, solo mientras se usa la app: determinar el estado federado, encontrar refugios, desfibriladores y puntos de emergencia, mostrar la posición para una llamada de emergencia o una señal de vida, mostrar el camino al punto de encuentro y comprobar lluvias torrenciales. La app consulta el servicio de ubicación del sistema, en Android su propio servicio de ubicación y no los servicios de Google Play.
- **Cámara**: leer códigos de barras y códigos QR y fotografiar provisiones o texto. El reconocimiento se hace en el dispositivo, en Android sin Google ML Kit.
- **Fotos**: asignar una imagen a un artículo de provisiones o a un enser, o traducir el texto de una foto.
- **Red local**: «Transferir sin red».
- **Notificaciones**: avisos y recordatorios, por ejemplo de fechas de caducidad, plazos y copias de seguridad. Todas las notificaciones se generan en el dispositivo; no hay mensajes push a través de un servidor.
- **Alarmas**, solo si lo pides: el reloj del apagón puede poner una alarma para un aparato propio. En iPhone y iPad (desde iOS 26) la pone el sistema, que antes pide permiso. En Android, la app de reloj del dispositivo recibe solo la hora y un texto que no nombra el aparato.
- **Face ID, Touch ID o huella dactilar**: desbloquear el bloqueo de la app, si lo activas. La app solo sabe si el sistema ha reconocido a la persona.
- **Actualización en segundo plano** en iOS e **inicio tras reiniciar** en Android: consultar avisos en segundo plano y volver a programar los recordatorios tras un reinicio.

Cada permiso se puede retirar en los ajustes del sistema. Las demás partes de la app siguen funcionando.

## Bases jurídicas

Lo que se introduce en la app lo trata la app en el dispositivo para ofrecer las funciones que quieres. Guardar y leer en el dispositivo es estrictamente necesario para ello (art. 25, apdo. 2, n.º 2 de la ley alemana TDDDG). Las consultas a los servicios indicados se hacen para prestar una función que abres o has configurado en la app (art. 6, apdo. 1, letra b del RGPD). Donde la app consulta sin que hagas nada, en los avisos y los puntos para el mapa sin conexión, se suma el interés legítimo de avisar a tiempo de peligros y de encontrar ayuda también sin red (art. 6, apdo. 1, letra f del RGPD). Los datos de salud y demás datos del hogar no van a ninguno de estos servicios.

## Plazo de conservación y borrado

Los datos del dispositivo se quedan hasta que los borras en la app o eliges «Eliminar el hogar y los datos locales». Tras «Eliminar el hogar y los datos locales» quedan los mapas, archivos y otros paquetes descargados, los propios archivos de documentos y la configuración de la app, como el idioma, el aspecto y el bloqueo de la app. La app borra los avisos caducados 30 días después de su fin, los resultados de búsqueda de refugios al cabo de una semana y las copias diarias al cabo de siete días. Las copias en copias de seguridad, carpetas compartidas y sus historiales en la nube las eliminas tú. Cuánto tiempo guardan sus registros los servicios indicados lo deciden ellos.

**Desinstalar la app.** En iPhone, iPad y Android, al desinstalar la app desaparecen también el hogar, las descargas y los ajustes; los archivos en carpetas elegidas por ti se quedan. En Mac, Windows y Linux los datos se quedan donde están. Allí elige antes «Eliminar el hogar y los datos locales» y, después de quitar la app, borra sus carpetas: en el Mac `~/Library/Containers/de.dasevo.preppsuite`, en Windows `%APPDATA%\de.dasevo\preppsuite`, en Linux `~/.local/share/de.dasevo.preppsuite` y `~/.cache/de.dasevo.preppsuite`. Si no has elegido otro lugar, los mapas y archivos descargados están allí en la carpeta «PreppSuite» dentro de Descargas. En la edición portátil los datos están en la carpeta «PreppSuite-Daten» de la unidad, también las partes del mapa que hayas visto y los archivos que compartas. Las versiones hasta la 3.3.0 los dejaban en el ordenador en el que se ejecutaban; la app los elimina cuando se vuelve a iniciar allí.

## Tus derechos

Frente al responsable tienes derecho de acceso, rectificación, supresión, limitación del tratamiento, portabilidad de los datos y oposición (art. 15 a 21 del RGPD). Como no recibe datos a través de la app, por lo general solo puede comunicarte que no tiene ninguno; los datos del dispositivo están en tus manos. Las solicitudes a los servicios indicados corresponden a sus operadores. También tienes derecho a presentar una reclamación ante una autoridad de control de protección de datos (art. 77 del RGPD), por ejemplo la del lugar donde vives.

Nadie está obligado a facilitar datos: la app funciona sin cuenta, y lo que funciona sin red funciona también sin los servicios indicados. No hay decisiones automatizadas en el sentido del art. 22 del RGPD.

## Cambios

Si cambia lo que guarda la app o a qué servicios consulta, esta información se adapta junto con la app. La app muestra siempre la versión que le corresponde.
