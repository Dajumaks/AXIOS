## 28 de noviembre de 2026 — Diseño inicial de almacenamiento

**Problema:** el sistema debe incorporar nuevas señales y correcciones del manual sin recompilar, y conservar el significado de las palabras según la versión utilizada.

**Alternativas consideradas:**
1. Guardar el vocabulario directamente en el código Swift.
2. Guardar el vocabulario en archivos externos sin historial.
3. Utilizar SQLite con versiones del léxico y registros históricos.

**Decisión:** utilizar SQLite. El esquema separa las entradas léxicas, versiones, números, reglas lingüísticas, señales, preguntas, correcciones, traducciones y validaciones.

**Justificación:** permite consultar cambios históricos, registrar traducciones y cargar información lingüística sin modificar los generadores.

**Prueba asociada:** ejecución del esquema SQL sobre una base SQLite vacía y comprobación de sus tablas y restricciones.

---

## 3 de diciembre de 2026 — Implementación del análisis morfológico español

**Objetivo:** incorporar un componente de análisis morfológico que permita reconocer formas verbales del español y recuperar su infinitivo, persona, número, tiempo verbal y tipo de construcción.

**Implementación realizada:**

1. Se creó el módulo `SpanishMorphology.swift` dentro de `Sources/AxiosCore/Morphology`.
2. Se implementaron los modelos para representar tiempos verbales, número gramatical y tipos de reglas morfológicas.
3. Se implementó un repositorio que consulta las reglas almacenadas en SQLite según la versión del léxico.
4. Se desarrolló el analizador morfológico para reconocer formas irregulares, terminaciones regulares y construcciones de futuro perifrástico.
5. Se modificó `data/schema.sql` para incorporar la tabla `spanish_morphology_rules`, con restricciones e índices de consulta.
6. Se creó `data/seed/spanish_morphology_rules.sql` con tres reglas iniciales.
7. Se integró el analizador en el ejecutable principal de AXIOS.

**Casos implementados:**

| Entrada | Infinitivo | Persona | Número | Tiempo | Construcción |
|---|---|---|---|---|---|
| vendrán | venir | 3 | plural | futuro | irregular_form |
| enviaron | enviar | 3 | plural | pasado | regular_suffix |
| van a llegar | llegar | 3 | plural | futuro | periphrastic_future |

**Pruebas automatizadas:**

Se creó `SpanishMorphologyTests.swift` con cuatro pruebas:
- Reconocimiento de la forma irregular `vendrán`.
- Reconocimiento de la forma regular `enviaron`.
- Reconocimiento del futuro perifrástico `van a llegar`.
- Rechazo de una forma desconocida (`xyz`).

**Resultados obtenidos en la ejecución conjunta posterior:**
- `swift build`: compilación completada correctamente.
- `swift test`: cuatro pruebas morfológicas, quince pruebas del parser y una prueba de integración con SQLite aprobadas (20 pruebas XCTest).
- Swift Testing: 24 pruebas aprobadas.

**Resultado:** el componente morfológico está implementado, conectado a SQLite e integrado en el ejecutable principal. Las reglas iniciales se consultan desde la base de datos y los tres casos de prueba funcionales producen los resultados esperados.

**Alcance actual:** las reglas implementadas constituyen una cobertura inicial y no representan todavía un analizador completo de todas las conjugaciones del español.

---

## 3 de diciembre de 2026 — Implementación del parser descendente recursivo

**Problema:** AXIOS necesita analizar la estructura de las preguntas y afirmaciones en español, identificar sus componentes y rechazar entradas que no correspondan con la gramática reconocida. La aceptación sintáctica no debe implicar que exista una traducción disponible en Kethari y Ozh.

**Alternativas consideradas:**
1. Analizar las entradas mediante condiciones dispersas sin una estructura gramatical documentada.
2. Implementar un parser descendente recursivo con producciones documentadas y consultas al léxico y al analizador morfológico.

**Decisión:** implementar un parser descendente recursivo y documentar el subconjunto gramatical reconocido en `Sources/AxiosCore/Resources/grammar/GRAMMAR.txt`, versión 1.2.

**Implementación realizada:**

1. Se creó `Sources/AxiosCore/Syntax/SpanishParser.swift`.
2. Se definieron los modelos para representar el tipo de oración, el verbo analizado, los complementos, las cantidades y la información del sujeto.
3. Se implementaron funciones de análisis correspondientes a la estructura general, preguntas interrogativas, cláusulas, sujetos, negación, grupos verbales y complementos.
4. Se integró el parser con el normalizador, el lexer, el léxico almacenado en SQLite y el analizador morfológico.
5. Se incorporó el reconocimiento de preguntas interrogativas, preguntas cerradas y afirmaciones.
6. Se incorporó el reconocimiento de sujetos explícitos y sujetos omitidos cuando el siguiente token permite iniciar un grupo verbal reconocido.
7. Se incorporó el reconocimiento de negación, infinitivos registrados, formas verbales respaldadas y futuro perifrástico reconocido por las reglas morfológicas.
8. Se incorporó el rechazo de palabras desconocidas, verbos adicionales no admitidos como complementos, números sin sustantivo y tokens sobrantes.
9. Se ajustaron los tipos `TokenType`, `SourcePosition` y `Token` para conformidad con `Sendable`.
10. Se documentaron las producciones y limitaciones del subconjunto gramatical en `GRAMMAR.txt`.

**Pruebas automatizadas:**

Se creó `Tests/AxiosTests/SpanishParserTests.swift` con quince pruebas para verificar:
- Rechazo de entradas vacías.
- Reconocimiento de afirmaciones en pasado.
- Reconocimiento de futuro perifrástico.
- Reconocimiento de infinitivos registrados.
- Reconocimiento de negación.
- Reconocimiento de preguntas cerradas.
- Reconocimiento de preguntas interrogativas.
- Reconocimiento de cantidades con sustantivos.
- Reconocimiento de verbos con sujeto omitido.
- Rechazo de oraciones sin verbo.
- Rechazo de palabras desconocidas.
- Rechazo de formas morfológicas cuyo infinitivo no está registrado.
- Rechazo de palabras desconocidas en complementos.
- Rechazo de verbos adicionales como complementos.
- Rechazo de números sin sustantivo.

**Problema encontrado y solución:** una prueba detectó que una palabra desconocida al inicio de una oración podía interpretarse incorrectamente como un sujeto omitido. Se ajustó el análisis del sujeto para permitir su omisión únicamente cuando el token actual puede iniciar un grupo verbal respaldado por el analizador morfológico o el léxico.

**Resultados obtenidos el 3 de diciembre de 2026:**
- `swift test --filter SpanishParserTests`: 15 pruebas aprobadas.
- `swift test`: 20 pruebas XCTest aprobadas, sin fallos.
- Swift Testing: 24 pruebas aprobadas.
- `swift build`: compilación completada correctamente.
- `git diff --check`: sin errores de formato en las diferencias revisadas.

**Resultado:** se cuenta con un parser descendente recursivo integrado con los componentes léxicos y morfológicos existentes, con pruebas automatizadas para el subconjunto documentado.

**Alcance y limitaciones actuales:** la gramática implementada es un subconjunto y no representa todavía toda la gramática española requerida por el proyecto. No se debe considerar que ya están cubiertos todos los pronombres, posesivos, complementos, tiempos verbales, concordancias o construcciones subordinadas. La aceptación sintáctica tampoco garantiza que existan traducciones respaldadas por el manual para ambos idiomas.
