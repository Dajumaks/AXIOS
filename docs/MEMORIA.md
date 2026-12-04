# AXIOS
## Memoria técnica del proyecto

**Autor:** Josué Daniel Castaño Montoya  
**Institución:** Universidad Autónoma de Manizales  
**Programa:** Ingeniería de Sistemas  
**Asignatura:** Procesadores de Lenguaje  
**Año:** 2026

---

# 1. Introducción

AXIOS es un proyecto de traductor desarrollado en Swift. Su propósito es procesar entradas en español y generar propuestas de traducción a dos lenguas construidas: Kethari y Ozh.

El sistema aplica técnicas de procesamiento de lenguajes mediante fases independientes: normalización, análisis léxico, corrección, análisis morfológico, análisis sintáctico, representación intermedia, generación y validación.

La información lingüística se almacena en una base de datos SQLite. Esto permite separar los datos y las reglas del código que ejecuta el procesamiento.

# 2. Objetivos

## 2.1. Objetivo general

Desarrollar un traductor basado en reglas que procese oraciones en español y genere propuestas de traducción a Kethari y Ozh, utilizando técnicas de análisis propias de los procesadores de lenguaje.

## 2.2. Objetivos específicos

- Normalizar las entradas en español.
- Implementar un analizador léxico manual.
- Reconocer información morfológica de los verbos.
- Implementar un parser descendente recursivo.
- Construir una representación intermedia independiente de los idiomas de destino.
- Generar traducciones mediante reglas lingüísticas y datos léxicos.
- Validar las traducciones de manera independiente.
- Almacenar preguntas, traducciones, señales y versiones del léxico en SQLite.

# 3. Alcance

AXIOS contempla el procesamiento de oraciones afirmativas, preguntas interrogativas y preguntas cerradas, de acuerdo con las estructuras reconocidas por su parser.

La implementación reconoce sujetos explícitos y omitidos, negación, grupos verbales, palabras interrogativas registradas, complementos nominales y cantidades asociadas a sustantivos.

También contempla reglas morfológicas para formas verbales regulares, irregulares y construcciones de futuro perifrástico.

El sistema debe evitar inventar equivalencias. Cuando la información léxica o lingüística no es suficiente, la traducción debe identificarse como incompleta o no disponible.

# 4. Arquitectura general

El procesamiento se organiza en las siguientes fases:

1. Normalización del texto.
2. Análisis léxico.
3. Corrección ortográfica.
4. Análisis morfológico.
5. Análisis sintáctico.
6. Construcción de la representación intermedia.
7. Generación de Kethari y Ozh.
8. Validación independiente de las traducciones.
9. Registro del resultado y consulta del historial.

SQLite proporciona información léxica, reglas morfológicas, reglas de los idiomas y datos de señales.

## 4.1. Flujo general

La secuencia lógica del procesamiento es:

Entrada en español → Normalizador → Lexer → Análisis léxico y corrección → Análisis morfológico → Parser → Representación intermedia → Generadores Kethari y Ozh → Validadores → Resultado e historial.

La base de datos proporciona información a los componentes que necesitan consultar palabras y reglas lingüísticas.

# 5. Normalización

El componente `SpanishNormalizer` prepara el texto para las fases posteriores.

Sus operaciones son:

- Conversión a minúsculas.
- Normalización de vocales acentuadas.
- Conservación de la letra ñ.
- Limpieza de signos de puntuación.
- Normalización de espacios.
- Conversión de números escritos en palabras a cifras cuando la secuencia es reconocida.

La implementación contempla unidades, decenas, centenas y miles, con un límite de 9999.

# 6. Análisis léxico

## 6.1. Autómata finito determinista

El analizador léxico está implementado manualmente en `SpanishLexer.swift`.

Utiliza cuatro estados:

- `start`: estado inicial.
- `readingWord`: lectura de palabras.
- `readingNumber`: lectura de números.
- `readingUnknown`: lectura de elementos no clasificados como palabras o números.

El lexer recorre la entrada carácter por carácter y agrupa los caracteres en tokens.

## 6.2. Transiciones

| Estado | Entrada | Acción |
|---|---|---|
| start | Letra | Inicia readingWord |
| start | Número | Inicia readingNumber |
| start | Otro carácter | Inicia readingUnknown |
| readingWord | Letra | Continúa la palabra |
| readingWord | Otro tipo | Emite el token e inicia el nuevo estado |
| readingNumber | Número | Continúa el número |
| readingNumber | Otro tipo | Emite el token e inicia el nuevo estado |
| readingUnknown | Letra o número | Emite el token e inicia el nuevo estado |
| readingUnknown | Otro carácter | Continúa el elemento desconocido |
| Cualquier estado | Espacio en blanco | Emite el token pendiente |

Cada token conserva su tipo, lexema y posición de origen.

El lexer registra línea y columna. Al encontrar un salto de línea incrementa la línea y reinicia la columna.

Los tipos emitidos son `word`, `number` y `unknown`.

# 7. Análisis morfológico

El analizador morfológico reconoce información asociada a las formas verbales:

- Infinitivo.
- Persona gramatical.
- Número gramatical.
- Tiempo verbal.
- Forma original.
- Tipo de construcción.

Se definen tres tiempos: presente, pasado y futuro; y dos números: singular y plural.

Las reglas se consultan desde SQLite y se clasifican en:

- `regular_suffix`: reconocimiento de terminaciones regulares.
- `irregular_form`: reconocimiento de formas irregulares exactas.
- `periphrastic_future`: reconocimiento de futuro perifrástico.

La construcción de futuro perifrástico contempla la estructura española «ir a + infinitivo». El infinitivo reconstruido debe estar registrado en el léxico para ser aceptado por el parser.

# 8. Análisis sintáctico y gramática formal

El análisis sintáctico recibe los tokens producidos por el lexer y comprueba si su organización corresponde con las estructuras reconocidas por AXIOS.

Se implementa mediante un parser descendente recursivo. Este enfoque permite analizar la secuencia de tokens mediante funciones que representan las estructuras gramaticales del español contempladas por el proyecto.

La gramática formal se documenta en el recurso externo:

`Sources/AxiosCore/Resources/grammar/GRAMMAR.txt`

La gramática sirve como referencia para las construcciones que reconoce el parser. Entre ellas se encuentran las oraciones afirmativas, negativas e interrogativas, además de las estructuras relacionadas con sujeto, verbo, complementos y expresiones temporales.

El parser utiliza la información léxica y morfológica para construir una representación estructurada de la oración. Si encuentra una estructura que no puede reconocer, no debe tratarla como una oración válida.

**Alcance:** el análisis sintáctico cubre las estructuras implementadas en el proyecto, pero no representa un análisis completo de todas las construcciones posibles del español. Algunas variaciones en el orden de los elementos de una pregunta pueden quedar fuera de la gramática reconocida.

# 9. Representación intermedia

Después del análisis sintáctico, AXIOS utiliza una representación intermedia (*Intermediate Representation* o IR).

Su propósito es separar el análisis de la oración española de la generación de los dos idiomas de destino. Así, los generadores no necesitan volver a interpretar directamente el texto original.

La representación intermedia reúne la información estructural y lingüística reconocida durante las etapas anteriores. Esta información sirve como entrada para los generadores de Kethari y Ozh.

La separación permite organizar el proceso de la siguiente manera:

1. El texto español se normaliza.
2. El lexer identifica los tokens.
3. La morfología aporta información sobre las formas verbales.
4. El parser comprueba la estructura de la oración.
5. La IR reúne la información reconocida.
6. Los generadores construyen las traducciones de destino.
7. Los validadores revisan las traducciones generadas.

# 10. Generación de Kethari

El generador de Kethari construye la salida a partir de la representación intermedia y de las entradas léxicas disponibles.

Las reglas lingüísticas documentadas para este idioma incluyen:

- Orden sintáctico sujeto, objeto y verbo (SOV).
- Sujeto obligatorio.
- Ausencia de artículos.
- Presente sin sufijo temporal.
- Pasado mediante el sufijo `-ok`.
- Futuro mediante el sufijo `-ime`.
- Negación mediante el prefijo `nu-`.
- Plural de sustantivos mediante el sufijo `-esh`.
- Número antes del sustantivo.
- Elemento interrogativo al comienzo de la pregunta y terminación `ka`.
- Poseedor antes del elemento poseído.

El generador consulta el vocabulario registrado. No debe crear equivalencias léxicas arbitrarias cuando una palabra no tiene respaldo en el léxico o en las señales admitidas por el sistema.

# 11. Generación de Ozh

El generador de Ozh produce la segunda traducción a partir de la misma representación intermedia.

Las reglas lingüísticas documentadas para este idioma incluyen:

- Orden sintáctico verbo, sujeto y objeto (VSO).
- Sujeto obligatorio.
- Ausencia de artículos.
- Partícula evidencial después del verbo: `zi`, `mar` o `tho`.
- Pasado mediante `ʔoka` al comienzo de la oración.
- Futuro mediante `venu` al comienzo de la oración.
- Negación mediante `ne` antes del verbo.
- Sustantivos sin marca de plural.
- Uso de números para expresar cantidades.
- Prefijo interrogativo verbal `ʔa-`.
- Elemento interrogativo al final de la pregunta.
- Poseedor después del elemento poseído.

La generación depende de que exista información suficiente para construir una salida que pueda validarse. En particular, el sistema no debe presentar como completa una traducción que carezca de un elemento obligatorio, como la partícula evidencial.

# 12. Validación de las traducciones

AXIOS incorpora validadores separados para Kethari y Ozh. Su función es revisar las salidas generadas antes de considerarlas traducciones aceptadas.

Los validadores comprueban aspectos léxicos y estructurales relacionados con las reglas implementadas para cada idioma.

La validación permite detectar, entre otros aspectos:

- Palabras que no están respaldadas por el vocabulario disponible.
- Orden de los elementos que no corresponde con las reglas del idioma.
- Uso incorrecto de marcas temporales o de negación.
- Elementos obligatorios ausentes.
- Marcas de plural o interrogación incompatibles con las reglas documentadas.

La validación de Kethari y la de Ozh se realizan de manera independiente. Por tanto, una salida puede superar la validación de un idioma y no superar la del otro.

Los validadores no sustituyen un análisis lingüístico completo. Su alcance corresponde a las reglas que se encuentran implementadas y cubiertas por las pruebas del proyecto. No se debe asumir que resuelven automáticamente información que no esté presente en la representación intermedia o en los recursos disponibles.


# 13. Diseño y almacenamiento de la base de datos

AXIOS utiliza SQLite para almacenar información sobre las preguntas, traducciones, señales y recursos lingüísticos. La estructura se define en `data/schema.sql`.

La base de datos contiene once tablas:

- `lexicon_versions`: versiones del léxico.
- `lexicon_entries`: equivalencias entre español, Kethari y Ozh.
- `signals`: señales recibidas y sus transcripciones.
- `questions`: preguntas originales, normalizadas y su estado.
- `corrections`: correcciones ortográficas y distancia calculada.
- `translations`: traducciones generadas para cada idioma.
- `validations`: resultados y explicaciones de las validaciones.
- `lexicon_changes`: historial de cambios del vocabulario.
- `numerals`: representaciones numéricas de los idiomas.
- `language_rules`: reglas lingüísticas de Kethari y Ozh.
- `spanish_morphology_rules`: reglas morfológicas del español.

## 13.1. Relaciones entre tablas

Las relaciones principales se establecen mediante claves foráneas:

- Una versión del léxico puede contener múltiples entradas.
- Una versión puede relacionarse con numerales y reglas lingüísticas.
- Una pregunta puede tener múltiples correcciones.
- Una pregunta puede tener registros de traducción.
- Una traducción puede tener registros de validación.
- Los cambios léxicos identifican la entrada y la versión correspondiente.

El modelo permite conservar la relación entre una pregunta, sus correcciones, sus traducciones y los resultados de validación. También permite mantener información histórica de las modificaciones del léxico.

AXIOS utiliza restricciones `CHECK`, claves únicas e índices para controlar determinados valores y facilitar las consultas.


# 14. Carga de recursos externos

AXIOS mantiene separados los recursos lingüísticos y el código fuente para facilitar su administración.

Entre los recursos del proyecto se encuentran:

- `Sources/AxiosCore/Resources/grammar/GRAMMAR.txt`: documentación de la gramática formal.
- `Sources/AxiosCore/Resources/lexicon/LEXICON.txt`: recurso léxico.
- `Sources/AxiosCore/Resources/signals/SIGNALS.txt`: recurso de señales.
- `data/seed/lexicon.csv`: datos iniciales del léxico.
- `data/seed/numerals.csv`: representaciones numéricas.
- `data/seed/signals.txt`: señales iniciales.
- `data/seed/spanish_morphology_rules.sql`: reglas morfológicas del español.

La tabla `signals` conserva el día de recepción, la voz identificada, la transcripción, el texto decodificado y el archivo de procedencia.

Las voces admitidas son `Kethari`, `Ozh` y `Desconocida`. La estructura permite registrar señales provenientes de archivos externos y consultar posteriormente la información almacenada.

# 15. Historial de procesamiento

El historial permite consultar las preguntas que han sido procesadas por AXIOS.

La información se conserva principalmente en las tablas `questions`, `corrections`, `translations` y `validations`.

El registro permite consultar el texto original, su normalización, las correcciones realizadas, las traducciones generadas y los resultados de validación disponibles.

La fecha de recepción permite realizar consultas desde una fecha determinada.

# 16. Interfaz de línea de comandos

AXIOS ofrece una interfaz de línea de comandos para ejecutar sus operaciones principales.

| Comando | Función |
|---|---|
| `swift run Axios traducir "texto"` | Procesar una oración y solicitar sus traducciones. |
| `swift run Axios cargar archivo` | Cargar un archivo de señales compatible. |
| `swift run Axios senales` | Consultar las señales registradas. |
| `swift run Axios historial` | Consultar el historial de preguntas. |
| `swift run Axios historial desde AAAA-MM-DD` | Consultar el historial desde una fecha. |
| `swift run Axios palabra término` | Consultar información de una palabra. |

La interfaz permite utilizar las funcionalidades principales del sistema desde una terminal, sin requerir una interfaz gráfica.

# 17. Pruebas y verificación

El proyecto incorpora pruebas automatizadas mediante el sistema de pruebas de Swift.

Las pruebas están distribuidas en archivos que cubren diferentes componentes:

- Normalización del español.
- Análisis léxico.
- Distancia de Levenshtein.
- Corrección ortográfica.
- Análisis morfológico.
- Análisis sintáctico.
- Representación intermedia.
- Repositorio de señales.
- Acceso a SQLite.
- Generación de Kethari y Ozh.
- Validación de traducciones.
- Integración de pares de traducción.

En la ejecución registrada el 4 de diciembre de 2026, `swift test` finalizó con:

- 46 pruebas XCTest aprobadas.
- 24 pruebas del sistema Swift Testing aprobadas.
- 70 pruebas aprobadas en total.
- 0 fallos.

También se verificó la compilación mediante `swift build`.

## 17.1. Pares de traducción

El proyecto incluye una prueba automatizada denominada `testTreintaParesDeTraduccionConLexicoRegistrado`, que contempla 30 pares de entrada y traducción esperada.

Esta prueba verifica los generadores con el léxico registrado. No demuestra que los 30 casos recorran necesariamente todo el proceso desde la entrada de texto hasta la ejecución de la interfaz de línea de comandos, el almacenamiento y la validación final.

Por tanto, sus resultados deben interpretarse como una comprobación de los generadores y no como 30 pruebas completas de extremo a extremo.

# 18. Alcance y limitaciones conocidas

AXIOS es un prototipo académico de procesamiento de lenguaje basado en reglas explícitas y recursos lingüísticos propios. No pretende sustituir un traductor de propósito general.

Entre sus limitaciones se encuentran:

- El análisis sintáctico reconoce las estructuras contempladas por la gramática implementada, no todas las construcciones posibles del español.
- La corrección ortográfica depende de las palabras disponibles y del mecanismo de distancia implementado.
- Los generadores dependen de la información registrada en el léxico y de los recursos disponibles.
- La selección automática de información evidencial para Ozh no está resuelta para todos los casos.
- Algunas construcciones interrogativas pueden no ser reconocidas por el parser.
- Las pruebas de los 30 pares verifican los generadores con léxico registrado, pero no equivalen a 30 pruebas completas de extremo a extremo.

Estas limitaciones permiten establecer con claridad qué funcionalidades están implementadas y cuáles requieren trabajo adicional.

# 19. Uso de herramientas de inteligencia artificial

Durante el desarrollo de AXIOS se utilizó ChatGPT como herramienta de apoyo para la comprensión de conceptos, revisión de errores, orientación durante la implementación y organización de la documentación.

La herramienta se empleó como asistencia y no como sustituto de la implementación, las pruebas ni la revisión del proyecto. El código, las decisiones técnicas y los resultados deben ser revisados y comprendidos por el autor, quien asume la responsabilidad académica sobre el trabajo entregado.

El uso de esta herramienta se declara con fines de transparencia y de acuerdo con las condiciones académicas aplicables a la asignatura.

# 20. Conclusiones

AXIOS integra las principales etapas de un procesador de lenguaje: normalización, análisis léxico, análisis morfológico, análisis sintáctico, representación intermedia y generación de salidas en dos idiomas.

La utilización de SQLite permite organizar los recursos lingüísticos, conservar el historial de procesamiento y registrar versiones del léxico. La separación entre generadores y validadores permite revisar de forma independiente las salidas de Kethari y Ozh.

El desarrollo permitió aplicar conceptos de procesadores de lenguaje, diseño de estructuras de datos, persistencia, pruebas automatizadas y organización modular de software.

El resultado es un prototipo académico funcional dentro del alcance de las estructuras y reglas implementadas, con limitaciones documentadas y posibilidades de ampliación.

