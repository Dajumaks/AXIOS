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

**Resultados obtenidos:**
- `swift build`: compilación completada correctamente.
- `swift test`: cuatro pruebas morfológicas aprobadas, cinco pruebas XCTest en total aprobadas y 24 pruebas de Swift Testing aprobadas.
- `swift run`: ejecución correcta del programa principal y comprobación de los tres análisis morfológicos.

**Resultado:** el componente morfológico está implementado, conectado a SQLite e integrado en el ejecutable principal. Las reglas iniciales se consultan desde la base de datos y los tres casos de prueba funcionales producen los resultados esperados.

**Alcance actual:** las reglas implementadas constituyen una cobertura inicial y no representan todavía un analizador completo de todas las conjugaciones del español.
