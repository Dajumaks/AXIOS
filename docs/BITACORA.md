
## 28 de noviembre de 2026 — Diseño inicial de almacenamiento

**Problema:** el sistema debe incorporar nuevas señales y correcciones del manual sin recompilar, y conservar el significado de las palabras según la versión utilizada.

**Alternativas consideradas:**
1. Guardar el vocabulario directamente en el código Swift.
2. Guardar el vocabulario en archivos externos sin historial.
3. Utilizar SQLite con versiones del léxico y registros históricos.

**Decisión:** utilizar SQLite. El esquema separa las entradas léxicas, versiones, números, reglas lingüísticas, señales, preguntas, correcciones, traducciones y validaciones.

**Justificación:** permite consultar cambios históricos, registrar traducciones y cargar información lingüística sin modificar los generadores.

**Prueba asociada:** ejecución del esquema SQL sobre una base SQLite vacía y comprobación de sus tablas y restricciones.
