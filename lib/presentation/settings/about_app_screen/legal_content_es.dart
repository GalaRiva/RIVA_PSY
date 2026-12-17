import 'dart:io' show Platform;

import 'drop_text_model.dart';

// Verbatim from rivapsy.com/privacidad, fetched 2026-08-02. Mirrors only
// Política de privacidad + Términos y condiciones de uso, matching
// legal_content_ru.dart's section breakdown and the app's existing
// two-document screen structure.
DropTextModel termsOfUseEs() => DropTextModel('Términos y condiciones de uso', <DropTextModel>[
      DropTextModel('1. Aceptación de los Términos', <String>[
        '''Los presentes Términos de Uso constituyen un acuerdo entre el Usuario y Galina Egorova, con domicilio en Alicante, España (en adelante, «RIVA», «RIVA PSY» o «nosotros»), y regulan el acceso y uso de la aplicación móvil RIVA PSY, del sitio web rivapsy.com y de cualquier servicio asociado.

El uso de la Aplicación, incluida la creación de una cuenta, implica la aceptación plena de estos Términos y de nuestra Política de Privacidad. Si no está de acuerdo, no utilice el Servicio.'''
      ]),
      DropTextModel('2. Edad mínima', <String>[
        '''Los servicios están destinados exclusivamente a personas mayores de 18 años. Si no cumple este requisito, no debe utilizar la Aplicación ni el sitio web.'''
      ]),
      DropTextModel('3. Objeto del Servicio', <String>[
        '''RIVA PSY proporciona al Usuario acceso a funcionalidades de autoconocimiento y bienestar emocional, incluyendo: un diario personal (registro SMER — situación, pensamientos, emociones, cuerpo, acciones), gráficos y análisis de estado emocional, grabaciones de voz personales, recomendaciones y ejercicios psicoeducativos, y meditaciones guiadas en audio.

La Aplicación reúne enfoques de varias corrientes de la psicología (TCC, DBT, terapia racional emotiva, terapia emocional-imaginativa, terapia corporal, arteterapia y otras): un mismo problema se puede trabajar con distintos métodos y el Usuario elige el que mejor le funciona. La Aplicación es de carácter educativo: no trata ni diagnostica y no sustituye a un psicoterapeuta.'''
      ]),
      DropTextModel('4. Naturaleza del Servicio — Aviso importante sobre salud mental', <String>[
        '''RIVA PSY no presta servicios médicos, psicológicos ni psiquiátricos profesionales. La Aplicación está dirigida a personas relativamente sanas que no presentan problemas de salud física o mental que supongan un riesgo vital para el Usuario u otras personas. RIVA no garantiza resultados terapéuticos específicos, y la falta de coincidencia entre el resultado obtenido y las expectativas del Usuario no constituye motivo de reclamación por prestación deficiente del servicio.

Si usted atraviesa una emergencia de salud mental o tiene pensamientos de hacerse daño, contacte inmediatamente con los servicios de emergencia de su país (en España: 112, o el Teléfono de la Esperanza: 717 003 717) o acuda a un profesional cualificado. RIVA PSY no es una herramienta de gestión de crisis.'''
      ]),
      DropTextModel('5. Registro', <String>[
        '''Para acceder a determinadas funciones, el Usuario deberá crear una cuenta proporcionando un nombre de usuario y una dirección de correo electrónico, o autenticarse mediante Google o Apple. El Usuario garantiza que la información proporcionada es veraz y se compromete a mantenerla actualizada. En la aplicación para iOS la suscripción puede comprarse sin cuenta: solo hace falta para usarla en otros dispositivos.'''
      ]),
      DropTextModel('6. Suscripciones y pagos', <String>[
        (Platform.isIOS ? '''El acceso completo a determinadas funciones (incluyendo el módulo "Obretención" y contenidos avanzados) requiere una suscripción de pago. En la app para iOS, las suscripciones se contratan y se pagan a través de la App Store (compras dentro de la app de Apple) y se gestionan en los ajustes de tu ID de Apple. RIVA no procesa ni almacena datos de pago (véase nuestra Política de Privacidad).''' : '''El acceso completo a determinadas funciones (incluyendo el módulo "Obretención" y contenidos avanzados) requiere una suscripción de pago. Las suscripciones se contratan y se pagan a través de nuestro sitio web (rivapsy.com), mediante un proveedor de pagos externo. RIVA no procesa ni almacena datos financieros completos (véase nuestra Política de Privacidad).''')
      ]),
      DropTextModel('7. Uso prohibido', <String>[
        '''El Usuario se compromete a no:

cargar, transmitir o distribuir contenido que contenga virus o código malicioso;
interferir con el funcionamiento de los servidores o redes asociados al Servicio;
arrendar, sublicenciar, adaptar o modificar la Aplicación o su documentación;
realizar ingeniería inversa, descompilar o desensamblar la Aplicación;
suplantar la identidad de RIVA, sus empleados u otros usuarios;
enviar comunicaciones comerciales o de spam no solicitadas a través del Servicio;
utilizar el Servicio con fines de manipulación de mercado o cualquier actividad ilícita.'''
      ]),
      DropTextModel('8. Propiedad intelectual', <String>[
        '''Todo el software, contenido, marcas, textos, gráficos y demás elementos del Servicio son propiedad de RIVA o de sus licenciantes legítimos y están protegidos por la normativa de propiedad intelectual aplicable. Queda prohibido cualquier uso no autorizado de dichos elementos.

Si usted es titular de derechos de propiedad intelectual y considera que algún contenido del Servicio vulnera sus derechos, contacte con support@rivapsy.com, identificándose e indicando el contenido concreto afectado.'''
      ]),
      DropTextModel('9. Confianza en la información publicada', <String>[
        '''La información proporcionada en el Servicio tiene fines exclusivamente informativos y educativos. No garantizamos su exactitud, integridad o utilidad para casos particulares. El Usuario asume bajo su propia responsabilidad cualquier decisión basada en dicha información.'''
      ]),
      DropTextModel('10. Enlaces a sitios de terceros', <String>[
        '''El Servicio puede contener enlaces a sitios web de terceros. RIVA no controla ni se responsabiliza del contenido de dichos sitios ni de los daños que pudieran derivarse de su uso.'''
      ]),
      DropTextModel('11. Limitación de responsabilidad', <String>[
        '''En la medida permitida por la ley aplicable, RIVA no será responsable de daños indirectos, incidentales o consecuentes derivados del uso o la imposibilidad de uso del Servicio. La responsabilidad total de RIVA frente al Usuario, en cualquier caso, no excederá el importe abonado por el Usuario por la suscripción durante los doce (12) meses anteriores al hecho que origine la reclamación.

Nada en esta cláusula limita los derechos irrenunciables que la normativa de consumidores y usuarios reconozca al Usuario conforme a la legislación española y de la Unión Europea.'''
      ]),
      DropTextModel('12. Limitación geográfica', <String>[
        '''El Servicio puede no estar disponible o ser adecuado en todas las jurisdicciones. El Usuario accede al Servicio bajo su propia responsabilidad y debe cumplir la legislación local aplicable.'''
      ]),
      DropTextModel('13. Indemnización', <String>[
        '''El Usuario se compromete a mantener indemne a RIVA frente a cualquier reclamación derivada del incumplimiento de estos Términos o del uso indebido del Servicio.'''
      ]),
      DropTextModel('14. Ley aplicable y jurisdicción', <String>[
        '''Estos Términos se rigen por la legislación española. Para la resolución de cualquier controversia, las partes se someten a los Juzgados y Tribunales de Alicante, sin perjuicio de los derechos que la normativa de protección de consumidores reconozca al Usuario para acudir a los tribunales de su domicilio.'''
      ]),
      DropTextModel('15. Política de reembolsos', <String>[
        (Platform.isIOS
            ? '''Una suscripción contratada en App Store se cancela y se reembolsa a través de App Store: cancele en los ajustes de su Apple ID y solicite el reembolso en reportaproblem.apple.com. Los usuarios residentes en la UE disponen, con carácter general, de un derecho de desistimiento de 14 días conforme a la normativa de protección de consumidores, salvo que dicho derecho se pierda por el inicio del suministro de contenido digital con el consentimiento expreso del Usuario.'''
            : '''Una suscripción contratada en App Store o Google Play se cancela y se reembolsa a través de esa tienda: cancele en los ajustes de su cuenta y solicite el reembolso en la página de soporte de la tienda (en App Store, reportaproblem.apple.com). Para una suscripción contratada en nuestro sitio web, consulte las condiciones indicadas en el momento de la contratación o contacte con support@rivapsy.com. Los usuarios residentes en la UE disponen, con carácter general, de un derecho de desistimiento de 14 días conforme a la normativa de protección de consumidores, salvo que dicho derecho se pierda por el inicio del suministro de contenido digital con el consentimiento expreso del Usuario.''')
      ]),
      DropTextModel('16. Otras condiciones', <String>[
        '''Uso durante la conducción: el Usuario no debe interactuar con la Aplicación mientras conduce. RIVA no se responsabiliza de accidentes o daños derivados del uso de la Aplicación durante la conducción.'''
      ]),
      DropTextModel('17. Modificaciones de estos Términos', <String>[
        '''Podremos modificar estos Términos en cualquier momento. Publicaremos la versión actualizada en esta página. El uso continuado del Servicio tras la publicación de cambios implica su aceptación.'''
      ]),
      DropTextModel('18. Contacto', <String>[
        '''Galina Egorova
Alicante, España
Email: support@rivapsy.com'''
      ]),
    ]);

DropTextModel privacyPolicyEs() => DropTextModel('Política de privacidad', <DropTextModel>[
      DropTextModel('1. Responsable del tratamiento', <String>[
        '''De conformidad con el Reglamento (UE) 2016/679 (RGPD) y la Ley Orgánica 3/2018, de Protección de Datos Personales y garantía de los derechos digitales (LOPDGDD), se informa al Usuario de que los datos personales serán tratados por:

Responsable del tratamiento: Galina Egorova
Domicilio: Alicante, España
Correo electrónico: support@rivapsy.com

En adelante, «RIVA», «RIVA PSY», «la Aplicación», «el Servicio» o «nosotros».'''
      ]),
      DropTextModel('2. Ámbito de aplicación', <String>[
        '''Esta Política regula el tratamiento de datos personales de los usuarios de la aplicación móvil RIVA PSY, del sitio web oficial (rivapsy.com) y de cualquier servicio digital asociado.

Al utilizar la Aplicación o el sitio web, el Usuario declara haber leído y comprendido esta Política y acepta el tratamiento de sus datos conforme a las condiciones aquí descritas. Si no está de acuerdo, deberá abstenerse de utilizar el Servicio.'''
      ]),
      DropTextModel('3. Definiciones', <String>[
        '''Datos personales: toda información relativa a una persona física identificada o identificable.
Tratamiento: cualquier operación sobre datos personales (recopilación, registro, conservación, consulta, uso, comunicación, supresión, etc.).
Usuario: toda persona física que utilice la Aplicación o el sitio web.
Encargado del tratamiento: persona física o jurídica que trata datos por cuenta del Responsable.
Servicios de terceros: servicios tecnológicos de empresas externas necesarios para el funcionamiento del Servicio.'''
      ]),
      DropTextModel('4. Principio de minimización de datos', <String>[
        '''RIVA PSY se diseña bajo el principio de minimización de datos: recopilamos únicamente lo estrictamente necesario para prestar el servicio, y evitamos por diseño el acceso a información sensible siempre que sea técnicamente posible. En particular:

El contenido de su diario emocional (registros SMER: situación, pensamientos, emociones, cuerpo, acciones) se almacena exclusivamente en su dispositivo (almacenamiento local), y RIVA no tiene acceso a dicho contenido en ningún momento.
Las grabaciones de voz (función "Desahógate") se crean y almacenan exclusivamente en su dispositivo. No se transmiten, procesan ni almacenan en nuestros servidores.'''
      ]),
      DropTextModel('5. Datos personales que recopilamos', <String>[
        '''5.1 Datos facilitados directamente por el Usuario

Dirección de correo electrónico
Nombre de usuario (username)
Edad
Sexo (cuando el Usuario decida proporcionarlo)
Idioma preferido
Estado de la suscripción/plan contratado
Información introducida voluntariamente al contactar con soporte (sugerencias, reportes de error)

5.2 Datos obtenidos automáticamente

Dirección IP
Identificadores del dispositivo
Versión del sistema operativo y modelo del dispositivo
Identificadores de Firebase
Registros técnicos (logs) y datos sobre errores o fallos
Token de notificaciones push (Firebase Cloud Messaging)

5.3 Datos de autenticación

Al iniciar sesión, podemos tratar información procedente de Firebase Authentication, Google Sign-In o Sign in with Apple. Las contraseñas nunca son almacenadas por RIVA en texto plano; la autenticación se gestiona mediante los mecanismos seguros de Firebase Authentication.'''
      ]),
      DropTextModel('6. Datos que NO recopilamos', <String>[
        '''RIVA no solicita ni recopila:

El contenido de su diario emocional ni sus grabaciones de voz (permanecen en su dispositivo, ver sección 4)
Datos biométricos ni genéticos
Documentos de identidad
Datos bancarios completos ni números de tarjeta
Categorías especiales de datos del art. 9 RGPD, salvo que el Usuario decida introducir voluntariamente dicha información en campos de texto libre de la Aplicación, en cuyo caso será tratada exclusivamente para prestar el servicio solicitado y permanecerá, igualmente, en su dispositivo si se trata de contenido del diario.'''
      ]),
      DropTextModel('7. Finalidades del tratamiento', <String>[
        '''Crear y administrar la cuenta del Usuario
Autenticar al Usuario y reconocer su estado de suscripción entre dispositivos
Prestar las funcionalidades de la Aplicación
Enviar notificaciones y recordatorios cuando el Usuario los haya habilitado
Facilitar copias de seguridad cuando el Usuario active dicha función de forma expresa
Responder a consultas de soporte
Mejorar el rendimiento, la estabilidad y la seguridad de la Aplicación
Detectar errores técnicos y prevenir usos fraudulentos
Cumplir obligaciones legales aplicables'''
      ]),
      DropTextModel('8. Base jurídica del tratamiento', <String>[
        '''Ejecución de un contrato o prestación del servicio solicitado (art. 6.1.b RGPD)
Consentimiento del Usuario (art. 6.1.a RGPD), revocable en cualquier momento
Cumplimiento de obligaciones legales (art. 6.1.c RGPD)
Interés legítimo del Responsable para garantizar seguridad y mejora continua (art. 6.1.f RGPD)'''
      ]),
      DropTextModel('9. Servicios de terceros', <String>[
        '''9.1 Firebase (Google LLC)

Utilizamos Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging (FCM) y Firebase Storage (para archivos de audio de recomendaciones/meditaciones, no para el diario del Usuario). Firestore almacena únicamente los datos de cuenta y suscripción descritos en la sección 5 — nunca el contenido del diario.
Firebase puede tratar: correo electrónico, identificadores únicos, identificadores del dispositivo, dirección IP, información técnica, registros y token de notificaciones push.
RIVA no utiliza actualmente Firebase Analytics.

9.2 Google Sign-In

Al iniciar sesión con Google, accedemos únicamente a la información autorizada por el Usuario (nombre, correo electrónico, identificador único). RIVA no tiene acceso a la contraseña de la cuenta de Google.

9.3 Sign in with Apple

Apple podrá facilitar identificador único, correo electrónico (real o privado, según configuración) y nombre. Se utiliza únicamente para gestionar la autenticación.

9.4 Google Drive API (copias de seguridad)

RIVA ofrece la posibilidad de crear y restaurar copias de seguridad generadas y controladas por el propio Usuario, mediante su cuenta de Google Drive. El acceso:

solo se solicita tras una acción expresa del Usuario;
se utiliza únicamente para crear o restaurar la copia de seguridad generada por la propia Aplicación;
no permite acceder, ver, modificar ni eliminar otros archivos de la cuenta del Usuario.

RIVA no realiza copias de seguridad automáticas ni periódicas sin la intervención del Usuario. El Usuario es responsable de gestionar y conservar sus propias copias de seguridad.

''' + (Platform.isIOS ? '''9.5 Pagos (App Store)

En la app para iOS, las suscripciones de pago se contratan y se pagan a través de la App Store (compras dentro de la app de Apple). Apple procesa el pago: RIVA no recopila ni almacena números de tarjeta, códigos CVV/CVC ni credenciales financieras. RIVA únicamente recibe de Apple información sobre el estado de la suscripción, el identificador de la transacción y las fechas, con el fin de activar el acceso correspondiente en la cuenta del Usuario.''' : '''9.5 Pagos (procesados a través del sitio web)

Las suscripciones de pago se contratan y procesan a través de nuestro sitio web (rivapsy.com), mediante un proveedor de pagos externo especializado (actualmente en integración). RIVA no recopila ni almacena números completos de tarjeta, códigos CVV/CVC ni credenciales financieras. RIVA únicamente recibe información sobre el estado del pago, el identificador de la transacción y la fecha del pago, con el fin de activar el acceso correspondiente en la cuenta del Usuario.''')
      ]),
      DropTextModel('10. Transferencias internacionales de datos', <String>[
        '''Algunos proveedores tecnológicos pueden tratar datos fuera del Espacio Económico Europeo (EEE), incluidos Estados Unidos. En tal caso, RIVA adoptará garantías equivalentes a las exigidas por el RGPD (decisiones de adecuación, Cláusulas Contractuales Tipo y/o medidas técnicas adicionales, incluido el cifrado cuando resulte apropiado).'''
      ]),
      DropTextModel('11. Conservación de los datos', <String>[
        '''Cuenta del Usuario (email, suscripción) — mientras la cuenta permanezca activa.
Contenido del diario / grabaciones de voz — no aplica, permanecen exclusivamente en el dispositivo del Usuario.
Copias de seguridad en Google Drive — bajo control exclusivo del Usuario, hasta que él las elimine.
Registros técnicos — hasta 24 meses, salvo necesidad de plazo superior por seguridad.
Información de pagos — durante el plazo exigido por la legislación fiscal y contable.
Consultas al servicio de soporte — hasta 24 meses desde la última comunicación.'''
      ]),
      DropTextModel('12. Seguridad de la información', <String>[
        '''Aplicamos medidas técnicas y organizativas apropiadas, incluyendo: cifrado de comunicaciones mediante HTTPS/TLS, autenticación segura mediante Firebase Authentication, control de acceso basado en el principio de mínimo privilegio, reglas de seguridad para Cloud Firestore y Firebase Storage, y procedimientos internos para la gestión de incidentes de seguridad.

En caso de violación de seguridad que afecte a los derechos de los Usuarios, RIVA actuará conforme a los artículos 33 y 34 del RGPD.'''
      ]),
      DropTextModel('13. Menores de edad', <String>[
        '''Los servicios de RIVA están dirigidos exclusivamente a personas mayores de 18 años, o mayores de la edad de consentimiento digital aplicable en su país de residencia. No recopilamos deliberadamente datos de menores. Si tenemos conocimiento de que hemos recopilado datos de un menor sin el consentimiento verificable de su tutor legal, procederemos a eliminarlos a la mayor brevedad.'''
      ]),
      DropTextModel('14. Uso futuro de Inteligencia Artificial', <String>[
        '''RIVA no utiliza actualmente funciones basadas en Inteligencia Artificial generativa. En el futuro, podríamos incorporar una función opcional de conversación con un asistente de IA. Cuando esta función esté disponible, se le informará específicamente antes de su activación, será de uso opcional y estará sujeta a una notificación de transparencia específica (AI Transparency Notice), disponible en nuestro sitio web.'''
      ]),
      DropTextModel('15. Cookies', <String>[
        '''El sitio web rivapsy.com utiliza cookies. Para más información, consulte nuestra Política de Cookies, disponible por separado. La Aplicación móvil no utiliza cookies de navegador, aunque los SDK de terceros descritos en la sección 9 pueden emplear identificadores técnicos equivalentes.'''
      ]),
      DropTextModel('16. Derechos del Usuario', <String>[
        '''Conforme al RGPD, el Usuario puede ejercer: derecho de acceso, rectificación, supresión, limitación del tratamiento, oposición, portabilidad, retirada del consentimiento, y derecho a no ser objeto de decisiones basadas únicamente en tratamiento automatizado con efectos jurídicos significativos.

El ejercicio de estos derechos es gratuito. Las solicitudes pueden remitirse a support@rivapsy.com. RIVA podrá solicitar información adicional para verificar la identidad del solicitante, y responderá en el plazo máximo de un (1) mes.'''
      ]),
      DropTextModel('17. Derecho a presentar una reclamación', <String>[
        '''El Usuario puede presentar una reclamación ante la Agencia Española de Protección de Datos (AEPD), o ante la autoridad de protección de datos competente de su país de residencia habitual dentro de la UE.'''
      ]),
      DropTextModel('18. Cambios en esta Política', <String>[
        '''Podremos actualizar esta Política periódicamente. Publicaremos la nueva versión en esta página, indicando la fecha de la última actualización. Se recomienda revisar esta página periódicamente.'''
      ]),
      DropTextModel('19. Contacto', <String>[
        '''Para cualquier duda relativa a esta Política de Privacidad: support@rivapsy.com'''
      ]),
    ]);
