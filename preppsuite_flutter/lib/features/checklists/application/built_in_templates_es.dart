/// The built-in checklists in Spanish (#108), by each row's clientId.
///
/// Shown in place of the German text only while a row still says exactly
/// what was shipped -- see `built_in_template_l10n.dart`. Legal references
/// stay German law: "Obligatorio" in the vehicle list means required by
/// the German StVZO, and says so.
library;

const builtInChecklistsEs = <String, String>{
  // Wasser
  '00000000-0000-4000-8000-000000000001': 'Agua',
  '00000000-0000-4000-8000-000000000102':
      'Bidones o recipientes de agua — también para agua de extinción y de '
      'uso doméstico, como dice la lista de la BBK',
  '00000000-0000-4000-8000-000000000103':
      'Filtro de agua o desinfectante para agua',
  // Erste Hilfe
  '00000000-0000-4000-8000-000000000002': 'Primeros auxilios',
  '00000000-0000-4000-8000-000000000201': 'Botiquín (DIN 13157)',
  '00000000-0000-4000-8000-000000000202': 'Termómetro clínico',
  '00000000-0000-4000-8000-000000000203':
      'Medicación habitual (en cantidad suficiente)',
  '00000000-0000-4000-8000-000000000204': 'Folleto de primeros auxilios',
  // Lebensmittel
  '00000000-0000-4000-8000-000000000003': 'Alimentos',
  '00000000-0000-4000-8000-000000000301':
      'Cereales, pan, patatas, pasta, arroz (3,5 kg por persona para 10 '
      'días)',
  '00000000-0000-4000-8000-000000000302':
      'Verduras y legumbres, p. ej. en conserva (4 kg por persona para 10 '
      'días)',
  '00000000-0000-4000-8000-000000000303':
      'Fruta y frutos secos (2,5 kg por persona para 10 días)',
  '00000000-0000-4000-8000-000000000304':
      'Leche y lácteos (2,6 kg por persona para 10 días)',
  '00000000-0000-4000-8000-000000000305':
      'Pescado, carne, huevos o huevo entero en polvo (1,5 kg por persona '
      'para 10 días)',
  '00000000-0000-4000-8000-000000000306':
      'Grasas y aceites (0,35 kg por persona para 10 días)',
  '00000000-0000-4000-8000-000000000307':
      'Provisiones que se pueden comer sin cocinar',
  // Hygiene
  '00000000-0000-4000-8000-000000000004': 'Higiene',
  '00000000-0000-4000-8000-000000000401': 'Jabón y desinfectante de manos',
  '00000000-0000-4000-8000-000000000402': 'Detergente para la ropa',
  '00000000-0000-4000-8000-000000000403': 'Cepillo y pasta de dientes',
  '00000000-0000-4000-8000-000000000404': 'Papel higiénico y toallitas húmedas',
  '00000000-0000-4000-8000-000000000405':
      'Bolsas de basura grandes y resistentes',
  '00000000-0000-4000-8000-000000000406': 'Guantes de limpieza',
  '00000000-0000-4000-8000-000000000407':
      'Inodoro de camping o cubo con tapa hermética — sin agua no funciona '
      'ninguna cisterna',
  '00000000-0000-4000-8000-000000000408':
      'Lo que este hogar necesite además: higiene femenina, pañales, '
      'material para incontinencia',
  // Strom- und Heizungsausfall
  '00000000-0000-4000-8000-000000000005': 'Corte de luz y de calefacción',
  '00000000-0000-4000-8000-000000000501': 'Linterna y pilas de repuesto',
  '00000000-0000-4000-8000-000000000502':
      'Velas, cerillas o mechero — nunca dejar velas encendidas sin '
      'vigilancia',
  '00000000-0000-4000-8000-000000000503':
      'Hornillo de camping con combustible — solo al aire libre o con buena '
      'ventilación, nunca en un espacio cerrado',
  '00000000-0000-4000-8000-000000000504':
      'Leña o carbón, si hay estufa o chimenea',
  '00000000-0000-4000-8000-000000000505':
      'Batería externa cargada para el teléfono',
  '00000000-0000-4000-8000-000000000506':
      'Ropa de abrigo, mantas, sacos de dormir',
  '00000000-0000-4000-8000-000000000507':
      'Pilas de los tamaños que se usan en casa',
  // Informiert bleiben
  '00000000-0000-4000-8000-000000000006': 'Mantenerse informado',
  '00000000-0000-4000-8000-000000000601':
      'Radio de pilas o de manivela para FM y DAB+',
  '00000000-0000-4000-8000-000000000602': 'Pilas de repuesto para la radio',
  '00000000-0000-4000-8000-000000000603':
      'La radio del coche como último recurso, si no funciona nada más',
  '00000000-0000-4000-8000-000000000604':
      'Teléfonos importantes en papel — un móvil sin batería no muestra '
      'ninguno',
  '00000000-0000-4000-8000-000000000605':
      'Números de emergencia: 112 para bomberos y ambulancia, 110 para la '
      'policía en Alemania',
  '00000000-0000-4000-8000-000000000606':
      'La app de avisos NINA de la BBK en el teléfono',
  // Wichtige Dokumente
  '00000000-0000-4000-8000-000000000007': 'Documentos importantes',
  '00000000-0000-4000-8000-000000000701':
      'Carpeta de documentos, a mano y siempre en el mismo sitio',
  '00000000-0000-4000-8000-000000000702':
      'Documento de identidad, pasaporte, permiso de conducir',
  '00000000-0000-4000-8000-000000000703':
      'Certificados de nacimiento, matrimonio y defunción',
  '00000000-0000-4000-8000-000000000704':
      'Cartilla de vacunación, tarjeta de alergias, plan de medicación',
  '00000000-0000-4000-8000-000000000705': 'Pólizas de seguro',
  '00000000-0000-4000-8000-000000000706':
      'Nota del registro de la propiedad, contratos de alquiler o de '
      'compraventa',
  '00000000-0000-4000-8000-000000000707':
      'Notificaciones de pensión, ingresos e impuestos',
  '00000000-0000-4000-8000-000000000708':
      'Títulos y certificados de cualificación',
  '00000000-0000-4000-8000-000000000709':
      'Copias compulsadas, guardadas aparte de los originales',
  '00000000-0000-4000-8000-000000000710':
      'Copias digitales en una memoria USB dentro de la carpeta',
  // Notgepäck
  '00000000-0000-4000-8000-000000000008': 'Mochila de emergencia',
  '00000000-0000-4000-8000-000000000801':
      'Una mochila por persona que pueda llevar sola',
  '00000000-0000-4000-8000-000000000802':
      'Medicación personal y un pequeño botiquín',
  '00000000-0000-4000-8000-000000000803': 'Carpeta de documentos',
  '00000000-0000-4000-8000-000000000804':
      'Comida y bebida para dos o tres días',
  '00000000-0000-4000-8000-000000000805':
      'Platos y cubiertos, navaja, abrelatas',
  '00000000-0000-4000-8000-000000000806':
      'Ropa resistente a la intemperie, ropa de recambio, calzado resistente',
  '00000000-0000-4000-8000-000000000807': 'Saco de dormir o manta',
  '00000000-0000-4000-8000-000000000808':
      'Artículos de higiene en formato de viaje',
  '00000000-0000-4000-8000-000000000809': 'Linterna, radio, pilas de repuesto',
  '00000000-0000-4000-8000-000000000810':
      'Dinero en efectivo en billetes pequeños — pagar con tarjeta necesita '
      'corriente',
  '00000000-0000-4000-8000-000000000811':
      'Teléfono, cable de carga, batería externa',
  '00000000-0000-4000-8000-000000000812':
      'Para cada niño, una tarjeta con su nombre y los números de los '
      'padres, llevada por dentro',
  // Sicherheit im Haus
  '00000000-0000-4000-8000-000000000009': 'Seguridad en casa',
  '00000000-0000-4000-8000-000000000901':
      'Detectores de humo en dormitorios, habitaciones infantiles y pasillo, '
      'revisados una vez al año',
  '00000000-0000-4000-8000-000000000902': 'Extintor revisado',
  '00000000-0000-4000-8000-000000000903': 'Manta ignífuga para la cocina',
  '00000000-0000-4000-8000-000000000904':
      'Detector de monóxido de carbono si se calienta o cocina con gas o '
      'combustible sólido',
  '00000000-0000-4000-8000-000000000905':
      'Mantener despejadas las vías de escape y recorrerlas con todos los de '
      'casa',
  '00000000-0000-4000-8000-000000000906':
      'Acordar un punto de encuentro fuera de casa',
  '00000000-0000-4000-8000-000000000907':
      'Saber dónde están las llaves de paso del gas y del agua y el '
      'interruptor general de la luz, y poder llegar a ellos',
  // Haustiere
  '00000000-0000-4000-8000-000000000010': 'Mascotas',
  '00000000-0000-4000-8000-000000001001': 'Comida para al menos diez días',
  '00000000-0000-4000-8000-000000001002':
      'Agua para los animales — la calculadora de provisiones la tiene en '
      'cuenta',
  '00000000-0000-4000-8000-000000001003':
      'Transportín o bolsa de transporte para cada animal',
  '00000000-0000-4000-8000-000000001004': 'Correa, collar, bozal',
  '00000000-0000-4000-8000-000000001005':
      'Cartilla de vacunación y número de microchip o de tatuaje',
  '00000000-0000-4000-8000-000000001006': 'Medicamentos del animal',
  '00000000-0000-4000-8000-000000001007': 'Manta y su juguete de siempre',
  '00000000-0000-4000-8000-000000001008':
      'Bolsas para excrementos, arena para gatos, lecho',
  '00000000-0000-4000-8000-000000001009':
      'Acordar un alojamiento de emergencia (vecinos, residencia de '
      'mascotas, protectora) y anotarlo en la tarjeta de emergencia del '
      'animal',
  // Hochwasser und Starkregen
  '00000000-0000-4000-8000-000000000011': 'Inundaciones y lluvias intensas',
  '00000000-0000-4000-8000-000000001101':
      'Consultar el mapa de peligro de inundación del estado federado para '
      'ver si la dirección puede verse afectada',
  '00000000-0000-4000-8000-000000001102':
      'Válvulas antirretorno en los desagües — revisadas una vez al año',
  '00000000-0000-4000-8000-000000001103':
      'Proteger las ventanas del sótano y los patios de luces contra la '
      'entrada de agua',
  '00000000-0000-4000-8000-000000001104':
      'Asegurar el depósito de gasóleo y la caldera para que el agua no los '
      'levante',
  '00000000-0000-4000-8000-000000001105':
      'Revisar el seguro de riesgos naturales — en Alemania, el seguro de '
      'hogar normal no cubre las inundaciones',
  '00000000-0000-4000-8000-000000001106':
      'No guardar nada insustituible en el sótano',
  '00000000-0000-4000-8000-000000001107':
      'Bomba sumergible, mangueras y sacos de arena a mano',
  '00000000-0000-4000-8000-000000001108':
      'Saber dónde se desconecta el circuito eléctrico del sótano',
  // Hitze und Dürre
  '00000000-0000-4000-8000-000000000012': 'Calor y sequía',
  '00000000-0000-4000-8000-000000001201':
      'Ventilar de noche y a primera hora de la mañana; de día, mantener '
      'cerradas ventanas y persianas',
  '00000000-0000-4000-8000-000000001202':
      'Beber más de lo habitual, aunque no se tenga sed',
  '00000000-0000-4000-8000-000000001203': 'Comidas ligeras, poco alcohol',
  '00000000-0000-4000-8000-000000001204':
      'Dejar los esfuerzos para las horas frescas',
  '00000000-0000-4000-8000-000000001205':
      'Guardar los medicamentos en un lugar fresco — muchos no aguantan 25 '
      'grados; lo indica el prospecto',
  '00000000-0000-4000-8000-000000001206':
      'Con calor, algunos medicamentos actúan de otra forma — revisarlos una '
      'vez con el médico de cabecera',
  '00000000-0000-4000-8000-000000001207':
      'Elegir una habitación fresca en casa',
  '00000000-0000-4000-8000-000000001208':
      'Pasar a ver a los vecinos mayores y a los que viven solos',
  '00000000-0000-4000-8000-000000001209':
      'No dejar nunca a niños ni animales en el coche',
  '00000000-0000-4000-8000-000000001210':
      'Conocer los signos de un golpe de calor: dolor de cabeza, náuseas, '
      'confusión, piel caliente y seca',
  '00000000-0000-4000-8000-000000001211':
      'Con sequía: en el bosque, nada de fuego ni de fumar, y no aparcar '
      'sobre hierba seca',
  // Sturm, Kälte und Schnee
  '00000000-0000-4000-8000-000000000013': 'Tormenta, frío y nieve',
  '00000000-0000-4000-8000-000000001301':
      'Asegurar los objetos sueltos del balcón, la terraza y el jardín antes '
      'de que llegue la tormenta',
  '00000000-0000-4000-8000-000000001303':
      'Hacer revisar con regularidad el tejado, los canalones y los árboles '
      'junto a la casa',
  '00000000-0000-4000-8000-000000001304':
      'Vigilar el peso de la nieve en tejados planos, cocheras y galerías '
      'acristaladas',
  '00000000-0000-4000-8000-000000001305':
      'Hacer revisar la calefacción antes del invierno',
  '00000000-0000-4000-8000-000000001306':
      'Proteger del hielo las tuberías de agua en espacios sin calefacción',
  '00000000-0000-4000-8000-000000001307':
      'Por si falla la calefacción: ropa de abrigo, mantas, sacos de dormir '
      '— y combustible si hay estufa',
  '00000000-0000-4000-8000-000000001308':
      'Sal o arena para el hielo y una pala para la nieve',
  '00000000-0000-4000-8000-000000001309':
      'En el coche: manta, pala, ropa de abrigo — y en invierno, no conducir '
      'con el depósito casi vacío',
  // Schutz suchen
  '00000000-0000-4000-8000-000000000014': 'Buscar refugio',
  '00000000-0000-4000-8000-000000001401':
      'Elegir la habitación más segura de la vivienda: interior, sin '
      'ventanas y, a ser posible, en el centro del edificio',
  '00000000-0000-4000-8000-000000001402':
      'Con tormenta o temporal: una planta baja, lejos de las ventanas',
  '00000000-0000-4000-8000-000000001403':
      'Con inundación: hacia arriba, nunca al sótano',
  '00000000-0000-4000-8000-000000001404':
      'Si hay una fuga de sustancias peligrosas: entrar, cerrar ventanas y '
      'puertas, apagar ventilación y aire acondicionado, encender la radio',
  '00000000-0000-4000-8000-000000001405':
      'Con explosión o temblor: lejos del cristal y de las fachadas '
      'acristaladas',
  '00000000-0000-4000-8000-000000001406':
      'Saber qué edificio sólido cercano ofrecería refugio',
  '00000000-0000-4000-8000-000000001407':
      'Conocer las vías de escape del edificio, también a oscuras',
  '00000000-0000-4000-8000-000000001408':
      'Un punto de encuentro por si el hogar se separa — también está en el '
      'plan de emergencia',
  '00000000-0000-4000-8000-000000001409':
      'Saber quién en el vecindario puede ayudar y quién necesita ayuda',
  // Mit Ängsten und Sorgen umgehen
  '00000000-0000-4000-8000-000000000015': 'Afrontar miedos y preocupaciones',
  '00000000-0000-4000-8000-000000001501':
      'Horas fijas para las noticias y, entre medias, desconectar a '
      'propósito',
  '00000000-0000-4000-8000-000000001502':
      'Solo fuentes fiables: avisos oficiales y radiotelevisión pública',
  '00000000-0000-4000-8000-000000001503':
      'Mantener la rutina diaria — sueño, comidas, movimiento',
  '00000000-0000-4000-8000-000000001504':
      'Hablar con otros en lugar de darle vueltas a solas',
  '00000000-0000-4000-8000-000000001505':
      'Hablar con los niños según su edad, tomar en serio sus preguntas y no '
      'quitar importancia a las cosas',
  '00000000-0000-4000-8000-000000001506':
      'Enseñar a los niños lo que el hogar tiene preparado — estar preparado '
      'quita miedo',
  '00000000-0000-4000-8000-000000001507':
      'Prestar atención a las señales: insomnio, irritabilidad, aislamiento',
  '00000000-0000-4000-8000-000000001508':
      'Telefonseelsorge, el teléfono de ayuda alemán: 0800 111 0 111 y '
      '0800 111 0 222, de día y de noche y gratis',
  '00000000-0000-4000-8000-000000001509':
      'Saber quién en casa necesitará más apoyo en una crisis',
  // Säuglinge, Pflege und Barrierefreiheit
  '00000000-0000-4000-8000-000000000016': 'Bebés, cuidados y accesibilidad',
  '00000000-0000-4000-8000-000000001601':
      'Alimentación infantil y agua hervida para diez días',
  '00000000-0000-4000-8000-000000001602':
      'Pañales, toallitas húmedas, cambiador',
  '00000000-0000-4000-8000-000000001603':
      'Material de cuidados para diez días: material para incontinencia, '
      'apósitos, desinfectante',
  '00000000-0000-4000-8000-000000001604':
      'Pilas de repuesto y cargadores para audífono, silla de ruedas, cama '
      'articulada',
  '00000000-0000-4000-8000-000000001605':
      'Para cada aparato que necesite corriente, aclarar la alternativa '
      'manual',
  '00000000-0000-4000-8000-000000001606':
      'Plan de medicación y documentación de cuidados en la carpeta de '
      'documentos',
  '00000000-0000-4000-8000-000000001607':
      'Aclarar quién ayuda a salir de casa si el ascensor no funciona',
  '00000000-0000-4000-8000-000000001608':
      'Avisar a los vecinos y al servicio de cuidados de quién necesita '
      'ayuda en casa',
  '00000000-0000-4000-8000-000000001609':
      'Rellenar una tarjeta de emergencia para cada persona — en PreppSuite, '
      'en Hogar',
  // Hausapotheke
  '00000000-0000-4000-8000-000000000017': 'Botiquín de casa',
  '00000000-0000-4000-8000-000000001701': 'Analgésicos y antitérmicos',
  '00000000-0000-4000-8000-000000001702':
      'Remedios para los síntomas del resfriado',
  '00000000-0000-4000-8000-000000001703':
      'Remedios para la diarrea, los vómitos y las náuseas',
  '00000000-0000-4000-8000-000000001704':
      'Electrolitos para reponer la pérdida de líquidos — con diarrea, el '
      'peligro es la deshidratación, no la diarrea',
  '00000000-0000-4000-8000-000000001705':
      'Gotas o spray nasal descongestionante',
  '00000000-0000-4000-8000-000000001706': 'Desinfectante para piel y heridas',
  '00000000-0000-4000-8000-000000001707': 'Pomada para quemaduras y heridas',
  '00000000-0000-4000-8000-000000001708':
      'Algo para las quemaduras solares y las picaduras de insectos',
  '00000000-0000-4000-8000-000000001709':
      'Gel frío para esguinces y contusiones',
  '00000000-0000-4000-8000-000000001710':
      'Revisar las fechas de caducidad — si están en el inventario, la app '
      'avisa sola',
  // Falschmeldungen erkennen
  '00000000-0000-4000-8000-000000000018': 'Reconocer bulos',
  '00000000-0000-4000-8000-000000001801':
      '¿Quién lo publicó primero? Remitente, nombre real, aviso legal',
  '00000000-0000-4000-8000-000000001802':
      '¿Se citan fuentes que se puedan comprobar?',
  '00000000-0000-4000-8000-000000001803':
      '¿Informa lo mismo una segunda fuente fiable?',
  '00000000-0000-4000-8000-000000001804':
      'Un solo «no» a estas tres preguntas basta para no reenviarlo',
  '00000000-0000-4000-8000-000000001805':
      'Una imagen puede ser auténtica y aun así ser de hace dos años — '
      'preguntar por la fecha y el lugar, no solo por la autenticidad',
  '00000000-0000-4000-8000-000000001806':
      'Los avisos oficiales están en PreppSuite con su fuente — mirar ahí y '
      'no en mensajes reenviados',
  '00000000-0000-4000-8000-000000001807':
      'En caso de duda, preguntar al ayuntamiento o a la central de '
      'emergencias, no a los chats de grupo',
  '00000000-0000-4000-8000-000000001808':
      'La radio pública cuando la red se cae o está saturada',
  '00000000-0000-4000-8000-000000001809':
      'Cuestionar en lugar de reenviar — un bulo que uno mismo compartió '
      'vuelve como si fuera una confirmación',
  // Wenn der Strom ausfällt
  '00000000-0000-4000-8000-000000000019': 'Cuando se va la luz',
  '00000000-0000-4000-8000-000000001910':
      'Sin corriente tampoco sale agua del grifo — entonces solo cuenta la '
      'reserva de agua propia',
  '00000000-0000-4000-8000-000000001901':
      'Mantener cerrados el frigorífico y el congelador — cada vez que se '
      'abren se pierden horas',
  '00000000-0000-4000-8000-000000001902':
      'Generador y combustible solo al aire libre, a 6 metros como mínimo de '
      'ventanas, puertas y del garaje adosado',
  '00000000-0000-4000-8000-000000001903':
      'Un detector de monóxido de carbono en cada planta — el gas no tiene '
      'color ni olor',
  '00000000-0000-4000-8000-000000001904':
      'Hornillos, barbacoas y carbón solo al aire libre, nunca en casa, en '
      'el sótano ni en el garaje',
  '00000000-0000-4000-8000-000000001905':
      'Desenchufar aparatos y electrónica — la corriente vuelve con un pico '
      'de tensión',
  '00000000-0000-4000-8000-000000001906':
      'Para aparatos médicos eléctricos, hacer antes un plan con la consulta '
      'médica',
  '00000000-0000-4000-8000-000000001907':
      'Para medicamentos que deben conservarse en frío: preguntar antes '
      'cuánto tiempo pueden estar a más temperatura',
  '00000000-0000-4000-8000-000000001908':
      'Lo perecedero que haya estado dos horas por encima de 4 °C se tira — '
      'y nunca probarlo para decidirlo',
  // Hochwasser: wenn es soweit ist
  '00000000-0000-4000-8000-000000000020': 'Inundación: cuando llega',
  '00000000-0000-4000-8000-000000002001':
      'No bajar al sótano. Ni un momento, ni para salvar cosas — las '
      'habitaciones se llenan más rápido de lo que uno sale',
  '00000000-0000-4000-8000-000000002002':
      'Apagar aparatos y calefacción en las habitaciones que puedan '
      'inundarse; en caso de duda, cortar toda la corriente (bajar los '
      'fusibles)',
  '00000000-0000-4000-8000-000000002003': 'Sellar ventanas, puertas y desagües',
  '00000000-0000-4000-8000-000000002004':
      'Sacar a tiempo el coche del garaje y del aparcamiento subterráneo — '
      'con inundación, un aparcamiento subterráneo se convierte en una '
      'trampa',
  '00000000-0000-4000-8000-000000002005':
      'No circular ni caminar por calles inundadas; no se ve si el firme '
      'sigue ahí',
  '00000000-0000-4000-8000-000000002006':
      'Evitar las orillas — pueden estar socavadas y desprenderse',
  '00000000-0000-4000-8000-000000002007':
      'Seguir los niveles del agua y los avisos, radio encendida, obedecer '
      'las indicaciones de los equipos de emergencia',
  '00000000-0000-4000-8000-000000002008':
      'Pasar a ver a los vecinos que no puedan subir por sí mismos',
  '00000000-0000-4000-8000-000000002009':
      'Después: entrar en sótanos inundados solo cuando sea seguro que la '
      'corriente está cortada',
  // Sturm und Unwetter: wenn es soweit ist
  '00000000-0000-4000-8000-000000000021': 'Tormenta y temporal: cuando llega',
  '00000000-0000-4000-8000-000000002101':
      'Quedarse dentro del edificio, no bajo los árboles ni junto a la '
      'fachada',
  '00000000-0000-4000-8000-000000002102':
      'Cerrar todas las ventanas, también las del tejado, y bajar las '
      'persianas',
  '00000000-0000-4000-8000-000000002103':
      'A una habitación interior de la planta baja — no al sótano, que puede '
      'inundarse con lluvias intensas',
  '00000000-0000-4000-8000-000000002104':
      'No subir al desván ni al tejado mientras sople el viento',
  '00000000-0000-4000-8000-000000002105': 'Desenchufar los aparatos sensibles',
  '00000000-0000-4000-8000-000000002106':
      'Si el tejado está muy dañado, mantenerse bien lejos de la casa',
  '00000000-0000-4000-8000-000000002107':
      'Después: avisar de los cables caídos, no tocarlos nunca',
  '00000000-0000-4000-8000-000000002108':
      'Después: fotografiar los daños antes de recoger',
  // Fahrzeug
  '00000000-0000-4000-8000-000000000024': 'Vehículo',
  '00000000-0000-4000-8000-000000002201':
      'Obligatorio: un triángulo de emergencia (StVZO alemana, § 53a, apdo. '
      '2, n.º 1)',
  '00000000-0000-4000-8000-000000002202':
      'Obligatorio: un chaleco reflectante según DIN EN 471 o EN ISO 20471 '
      '(StVZO alemana, § 53a, apdo. 2, n.º 3)',
  '00000000-0000-4000-8000-000000002203':
      'Obligatorio: un botiquín según DIN 13164, edición de 1998 o 2014, en '
      'un recipiente cerrado (StVZO alemana, § 35h, apdo. 3)',
  '00000000-0000-4000-8000-000000002204':
      'Revisar la fecha de caducidad del botiquín — lo obligatorio es el '
      'botiquín, no su antigüedad, pero el material viejo ya no pega',
  '00000000-0000-4000-8000-000000002205':
      'No obligatorio, pero útil: un chaleco reflectante por asiento, a mano '
      'dentro del coche y no en el maletero',
  '00000000-0000-4000-8000-000000002206':
      'No dejar nunca que el depósito o la batería bajen de la mitad',
  '00000000-0000-4000-8000-000000002207':
      'Presión y dibujo de los neumáticos, y rueda de repuesto o kit '
      'antipinchazos, revisados',
  '00000000-0000-4000-8000-000000002208':
      'Aceite, refrigerante y líquido limpiaparabrisas rellenados',
  '00000000-0000-4000-8000-000000002209':
      'Todas las luces revisadas, con bombillas de repuesto',
  '00000000-0000-4000-8000-000000002210':
      'Cables de arranque y cuerda de remolque',
  '00000000-0000-4000-8000-000000002211':
      'Linterna o frontal con pilas cargadas',
  '00000000-0000-4000-8000-000000002212':
      'Batería externa cargada y cable de carga para el teléfono',
  '00000000-0000-4000-8000-000000002213':
      'Agua y algo de comer que se conserve, en el vehículo',
  '00000000-0000-4000-8000-000000002214':
      'Manta, calzado resistente y chubasquero',
  '00000000-0000-4000-8000-000000002215':
      'Efectivo en billetes pequeños — sin corriente no se puede pagar con '
      'tarjeta',
  '00000000-0000-4000-8000-000000002216':
      'Mapa en papel de la zona, por si no hay cobertura ni batería',
  '00000000-0000-4000-8000-000000002217':
      'Punto de encuentro y ruta alternativa acordados con la familia',
  '00000000-0000-4000-8000-000000002218':
      'Invierno: rascador de hielo, escobilla, anticongelante en el '
      'limpiaparabrisas, manta',
  '00000000-0000-4000-8000-000000002219':
      'Invierno: cadenas para la nieve donde hagan falta — y probadas una '
      'vez en seco',
  '00000000-0000-4000-8000-000000002220':
      'Verano: protección solar y agua también para trayectos cortos',
  '00000000-0000-4000-8000-000000002221':
      'Aparcar el vehículo de forma que pueda salir sin maniobrar',
  // Pflege zu Hause: Vorsorge für Angehörige (AOK)
  '00000000-0000-4000-8000-000000000025':
      'Cuidados en casa: preparación para familiares (AOK)',
  '00000000-0000-4000-8000-000000002501':
      'Acordar una red de apoyo: quién se encarga de qué y durante cuánto '
      'tiempo, quién coordina, quién tiene las llaves – preguntar también a '
      'los vecinos más cercanos',
  '00000000-0000-4000-8000-000000002502':
      'Planificar los cuidados sin el servicio de cuidados; preguntar al '
      'servicio qué puede hacer en una emergencia',
  '00000000-0000-4000-8000-000000002503':
      'Enseñar a todas las personas que ayudan las tareas de cuidado '
      'necesarias, por ejemplo con un curso de cuidados',
  '00000000-0000-4000-8000-000000002504':
      'El médico de cabecera y el servicio de cuidados saben si se necesitan '
      'respiradores o aparatos de oxígeno',
  '00000000-0000-4000-8000-000000002505':
      'Hacer con la consulta médica un plan para cortes de luz que incluya '
      'cuánto tiempo siguen siendo utilizables los medicamentos refrigerados '
      'a una temperatura inadecuada',
  '00000000-0000-4000-8000-000000002506':
      'Termómetros en el frigorífico y el congelador',
  '00000000-0000-4000-8000-000000002507':
      'Con oxígeno o respiración asistida: tener preparados el material '
      'necesario y baterías adicionales',
  '00000000-0000-4000-8000-000000002508':
      'Con un colchón antiescaras eléctrico: tener de reserva un colchón de '
      'espuma normal',
  '00000000-0000-4000-8000-000000002509':
      'Con dieta triturada: comida triturada en tarros y una reserva de '
      'nutrición líquida, porque la batidora no funciona sin corriente',
  '00000000-0000-4000-8000-000000002510':
      'Material de cuidados para varios días: guantes desechables, '
      'desinfectante de manos, material para incontinencia, agujas de '
      'inyección, pluma de insulina',
  '00000000-0000-4000-8000-000000002511':
      'Medicamentos para varios días en casa',
  '00000000-0000-4000-8000-000000002512':
      'Bolsas de basura y un cubo con tapa para residuos y excrementos',
  '00000000-0000-4000-8000-000000002513':
      'Termos o botellas térmicas para agua caliente y bebidas',
  '00000000-0000-4000-8000-000000002514':
      'La teleasistencia, el teléfono y el timbre dejan de funcionar sin '
      'corriente: acordar con los vecinos señales con golpes o con luz y '
      'dejar junto al teléfono una lista de números en papel',
  '00000000-0000-4000-8000-000000002515':
      'Aclarar cómo se puede evacuar a tiempo a la persona dependiente y '
      'quién la acoge fuera de la zona de peligro',
  '00000000-0000-4000-8000-000000002516':
      'Bolsa de emergencia: lista de teléfonos, medicamentos, documento de '
      'identidad, dinero en efectivo, tarjeta sanitaria, cartilla de '
      'vacunación, llaves, teléfono cargado, artículos de higiene y de '
      'cuidados para unos días, ropa',
  // Heizung aus im Winter
  '00000000-0000-4000-8000-000000000026': 'Sin calefacción en invierno',
  '00000000-0000-4000-8000-000000002601':
      'No calentarse nunca con barbacoa, cocina de gas, hornillo de camping '
      'ni estufa de terraza: el monóxido de carbono no huele y mata',
  '00000000-0000-4000-8000-000000002602':
      'Usar solo aparatos de calefacción autorizados para interiores y poner '
      'un detector de monóxido de carbono en la habitación',
  '00000000-0000-4000-8000-000000002603':
      'Dolor de cabeza, mareo o náuseas: salir enseguida al aire libre y '
      'llamar desde allí al 112 – los pasos están en Primeros auxilios, '
      '«Kohlenmonoxid»',
  '00000000-0000-4000-8000-000000002604':
      'Todos en una habitación, con las puertas de las demás cerradas; una '
      'toalla en la rendija de la puerta frena la corriente de aire',
  '00000000-0000-4000-8000-000000002605':
      'Ventilar con regularidad: abrir la ventana del todo unos minutos y '
      'volver a cerrarla',
  '00000000-0000-4000-8000-000000002606':
      'Cerrar cortinas y persianas al anochecer',
  '00000000-0000-4000-8000-000000002607':
      'Ponerse varias capas finas, además de mantas y sacos de dormir; '
      'levantarse y moverse cada hora',
  '00000000-0000-4000-8000-000000002608':
      'Comer con regularidad y tomar bebidas calientes, nada de alcohol',
  '00000000-0000-4000-8000-000000002609':
      'Cerrar y vaciar las tuberías de agua de las habitaciones que se '
      'enfrían antes de que se hielen; antes, llenar recipientes con agua '
      'potable. De alquiler: preguntar a la administración',
  '00000000-0000-4000-8000-000000002610':
      'Tubería helada: cerrar la llave de paso general y no descongelarla '
      'nunca con una llama',
  '00000000-0000-4000-8000-000000002611':
      'Pasar a ver a los vecinos mayores, enfermos o que viven solos',
  '00000000-0000-4000-8000-000000002612':
      'Demasiado frío para quedarse, sobre todo con un bebé, mayores o '
      'enfermos: ir con familiares, vecinos o al punto de atención del '
      'municipio',
  '00000000-0000-4000-8000-000000002613':
      'Alguien está somnoliento o confuso, o deja de tiritar: llamar al 112, '
      'es una hipotermia – los pasos están en Primeros auxilios',
  // Abkochgebot: was mit Leitungswasser geht
  '00000000-0000-4000-8000-000000000027':
      'Orden de hervir el agua: para qué sirve el agua del grifo',
  '00000000-0000-4000-8000-000000002701':
      'Primero, leer el aviso: si dice «nicht verwenden» (no usar), esta '
      'lista no vale; en ese caso, hervir tampoco ayuda',
  '00000000-0000-4000-8000-000000002702':
      'Cuánto tiempo hay que hervir y dejar enfriar el agua lo dice el aviso',
  '00000000-0000-4000-8000-000000002703':
      'Solo agua hervida o embotellada: beber, también en infusiones, zumos '
      'diluidos y en la cafetera',
  '00000000-0000-4000-8000-000000002704':
      'Solo agua hervida o embotellada: biberones y papillas',
  '00000000-0000-4000-8000-000000002705':
      'Solo agua hervida o embotellada: lavarse los dientes',
  '00000000-0000-4000-8000-000000002706':
      'Solo agua hervida o embotellada: lavar fruta, verdura y ensalada, y '
      'todo lo que se come crudo',
  '00000000-0000-4000-8000-000000002707':
      'Solo agua hervida o embotellada: cubitos de hielo',
  '00000000-0000-4000-8000-000000002708':
      'Solo agua hervida o embotellada: fregar los platos a mano',
  '00000000-0000-4000-8000-000000002709':
      'Solo agua hervida y enfriada: limpiar heridas abiertas; lavar con '
      'ella también a niños pequeños, enfermos y personas con pocas defensas',
  '00000000-0000-4000-8000-000000002710':
      'Se puede seguir: ducharse sin tragar agua y lavarse las manos con '
      'jabón; antes, cubrir las heridas abiertas con un apósito impermeable',
  '00000000-0000-4000-8000-000000002711':
      'Se puede seguir: lavadora a partir de 40 °C, lavavajillas a partir de '
      '60 °C',
  '00000000-0000-4000-8000-000000002712':
      'Se puede seguir: tirar de la cisterna',
  '00000000-0000-4000-8000-000000002713':
      'El agua caliente quema: dejar la olla y el hervidor fuera del alcance '
      'de los niños',
  '00000000-0000-4000-8000-000000002714':
      'Avisar a los vecinos; seguir hirviendo hasta que la autoridad '
      'sanitaria levante la orden',
  // Es brennt
  '00000000-0000-4000-8000-000000000028': 'Hay fuego en casa',
  '00000000-0000-4000-8000-000000002801':
      'Apagarlo solo mientras el fuego sea pequeño y no corras peligro; si '
      'no, salir y cerrar la puerta de la habitación',
  '00000000-0000-4000-8000-000000002802':
      'Nunca echar agua a la grasa ardiendo: poner una tapa y apagar la cocina',
  '00000000-0000-4000-8000-000000002803':
      'Avisar a todos en la vivienda; ayudar a salir a niños, mayores y '
      'enfermos',
  '00000000-0000-4000-8000-000000002804':
      'Coger las llaves y el teléfono si están a mano y no buscar nada más',
  '00000000-0000-4000-8000-000000002805':
      'Cerrar las puertas al salir, pero sin llave',
  '00000000-0000-4000-8000-000000002806':
      'Salir por la escalera, nunca en ascensor',
  '00000000-0000-4000-8000-000000002807':
      'Nunca huir a través del humo: unas pocas respiraciones pueden matar. '
      'Si ya estás dentro del humo, sal a gatas, pegado al suelo',
  '00000000-0000-4000-8000-000000002808':
      'Escalera llena de humo: quedarse en la vivienda, cerrar la puerta de '
      'entrada y tapar la rendija con paños mojados',
  '00000000-0000-4000-8000-000000002809':
      'Después, ir a la habitación con ventana más alejada del humo y cerrar '
      'también su puerta',
  '00000000-0000-4000-8000-000000002810':
      'Gritar y hacer señas en la ventana; no saltar hasta que lo digan los '
      'bomberos',
  '00000000-0000-4000-8000-000000002811':
      'Llamar al 112 en cuanto estés a salvo: dónde es, qué arde, quién '
      'llama; esperar las preguntas. Si no puedes salir: decir el piso y la '
      'habitación',
  '00000000-0000-4000-8000-000000002812':
      'Fuera, comprobar que están todos. Si falta alguien, decírselo a los '
      'bomberos y no volver a entrar',
  '00000000-0000-4000-8000-000000002813':
      'Avisar a los vecinos e indicar el camino a los bomberos desde la calle',
  // Explosion oder Luftangriff
  '00000000-0000-4000-8000-000000000029':
      'Explosión o ataque aéreo: la habitación más segura',
  '00000000-0000-4000-8000-000000002901':
      'En la calle: entrar en el edificio sólido más cercano, un aparcamiento '
      'subterráneo o una estación de metro',
  '00000000-0000-4000-8000-000000002902':
      'Dentro: ir a una habitación sin ventanas, en el interior del '
      'edificio y con el menor número posible de paredes exteriores',
  '00000000-0000-4000-8000-000000002903':
      'Lo más abajo posible; lo que mejor protege es un sótano sin ventanas',
  '00000000-0000-4000-8000-000000002904':
      'Sin sótano: escalera, pasillo o baño interiores, pero nunca el ático',
  '00000000-0000-4000-8000-000000002905':
      'Dos paredes entre tú y el exterior: si cede la de fuera, la segunda '
      'frena esquirlas y escombros',
  '00000000-0000-4000-8000-000000002906':
      'Lejos de ventanas, cristales, puertas y entradas abiertas',
  '00000000-0000-4000-8000-000000002907': 'No usar el ascensor',
  '00000000-0000-4000-8000-000000002908':
      'Seguir la radio o una aplicación de avisos y quedarse hasta el fin de '
      'la alerta; llamar por teléfono solo en una emergencia',
  '00000000-0000-4000-8000-000000002909':
      'Después, contar con más explosiones: no tocar nada sospechoso, '
      'alejarse e informar de dónde está',
  '00000000-0000-4000-8000-000000002910':
      'Edificio dañado: salir por la escalera y ayudar a otros mientras no '
      'corras peligro',
  '00000000-0000-4000-8000-000000002911':
      'Fuera, salir del polvo y mantenerse lejos del edificio dañado, al '
      'menos a la mitad de la altura que tenía',
  '00000000-0000-4000-8000-000000002912':
      'Olor a gas o un silbido: ninguna llama, ningún mechero, alejarse '
      'enseguida',
  '00000000-0000-4000-8000-000000002913':
      'Evitar los cables eléctricos sueltos, sobre todo donde salga agua',
  '00000000-0000-4000-8000-000000002914':
      'Heridos o fuego: llamar al 112 si aún no han llegado los servicios de '
      'emergencia',
  // Notruf geht nicht
  '00000000-0000-4000-8000-000000000030':
      'No funciona el teléfono de emergencias: cómo conseguir ayuda',
  '00000000-0000-4000-8000-000000003001':
      'Marcar el 112 en vez del 110: el 112 funciona también por las redes '
      'de otros operadores si falla la propia. En Alemania el teléfono '
      'necesita para ello una tarjeta SIM',
  '00000000-0000-4000-8000-000000003002':
      'Volver a intentarlo en otro sitio: en la calle, junto a una ventana '
      'o más arriba',
  '00000000-0000-4000-8000-000000003003':
      'Probar con otro teléfono, también el de los vecinos; el fijo '
      'conectado a un rúter solo funciona mientras el rúter tenga corriente',
  '00000000-0000-4000-8000-000000003004':
      'Con wifi: llamada de emergencia con la aplicación alemana nora, si '
      'ya estás registrado en ella',
  '00000000-0000-4000-8000-000000003005':
      'Encender la radio: cuando falla el número, las autoridades suelen '
      'anunciar números alternativos y puntos de atención',
  '00000000-0000-4000-8000-000000003006':
      'Peligro de muerte: prestar primeros auxilios y que otra persona '
      'vaya a buscar ayuda',
  '00000000-0000-4000-8000-000000003007':
      'Escribir en un papel la dirección, qué ha pasado y cuántos heridos '
      'hay, y dárselo a quien vaya',
  '00000000-0000-4000-8000-000000003008':
      'Ir a pie o en coche al hospital, la policía o los bomberos más '
      'cercanos; el mapa sin conexión los muestra sin red',
  '00000000-0000-4000-8000-000000003009':
      'Las comisarías y los parques pequeños no siempre están atendidos, '
      'sobre todo de noche: si no hay nadie, ir al siguiente',
  '00000000-0000-4000-8000-000000003010':
      'En un apagón largo, muchos municipios atienden parques de bomberos '
      'y puntos de encuentro de emergencia, donde alguien recoge los avisos',
};
