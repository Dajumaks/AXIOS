# AXIOS
### Sistema de análisis y traducción de oraciones del español a Kethari y Ozh

---

## 1. Información académica

| Dato | Información |
|---|---|
| **Proyecto** | AXIOS |
| **Autor** | Josué Daniel Castaño Montoya |
| **Universidad** | Universidad Autónoma de Manizales |
| **Programa** | Ingeniería de Sistemas |
| **Asignatura** | Procesadores de Lenguaje |
| **Año** | 2026 |
| **Lenguaje de programación** | Swift |
| **Base de datos** | SQLite |

---

## 2. Descripción del proyecto

AXIOS es un sistema de procesamiento de lenguaje desarrollado en Swift que recibe oraciones escritas en español, realiza su análisis lingüístico y genera representaciones en dos lenguas construidas: Kethari y Ozh.

El sistema integra diferentes etapas del procesamiento de lenguaje, entre ellas la normalización, el análisis léxico, la corrección ortográfica, el análisis morfológico, el análisis sintáctico y la generación de traducciones.

El proyecto utiliza una arquitectura modular y una base de datos SQLite para almacenar información léxica, reglas lingüísticas, señales, preguntas, correcciones, traducciones y resultados de validación.

AXIOS también permite cargar información desde archivos externos, consultar el historial de traducciones y buscar palabras en el léxico registrado.

El propósito principal es aplicar los fundamentos estudiados en la asignatura Procesadores de Lenguaje mediante la construcción de un sistema que procese entradas lingüísticas utilizando técnicas implementadas directamente en el proyecto.

---

## 3. Objetivos

### Objetivo general

Desarrollar un sistema de procesamiento de lenguaje que analice oraciones en español y genere traducciones a Kethari y Ozh, aplicando técnicas de análisis léxico, morfológico y sintáctico, representación intermedia, generación lingüística y validación.

### Objetivos específicos

- Implementar un proceso de normalización de texto en español.
- Construir un analizador léxico mediante un autómata finito determinista.
- Incorporar un mecanismo de corrección ortográfica basado en distancia de Levenshtein.
- Analizar formas morfológicas del español mediante reglas almacenadas.
- Implementar un analizador sintáctico descendente recursivo.
- Construir una representación intermedia para separar el análisis de la generación de traducciones.
- Generar resultados en Kethari y Ozh.
- Validar las estructuras generadas mediante validadores independientes.
- Gestionar información lingüística mediante SQLite.
- Permitir la incorporación de señales desde archivos externos.
- Mantener un historial de preguntas, traducciones y validaciones.
- Documentar las decisiones de diseño, implementación y pruebas.

---

## 4. Fundamentos lingüísticos

AXIOS trabaja con dos lenguas construidas que poseen reglas gramaticales diferentes.

### 4.1. Kethari

Kethari utiliza las siguientes características gramaticales:

| Característica | Regla |
|---|---|
| Orden básico | Sujeto - Objeto - Verbo (SOV) |
| Sujeto | Obligatorio |
| Tiempo pasado | Sufijo `-ok` |
| Tiempo futuro | Sufijo `-ime` |
| Tiempo presente | No utiliza sufijo temporal |
| Negación | Prefijo `nu-` |
| Plural | Sufijo `-esh` en sustantivos |
| Números | Se ubican antes del sustantivo |
| Interrogativos | Se ubican al comienzo de la oración |
| Preguntas | Finalizan con `ka` |
| Posesión | El poseedor aparece antes del elemento poseído |
| Artículos | No utiliza artículos |

### 4.2. Ozh

Ozh presenta una organización gramatical diferente:

| Característica | Regla |
|---|---|
| Orden básico | Verbo - Sujeto - Objeto (VSO) |
| Sujeto | Obligatorio |
| Evidencialidad | Requiere una partícula evidencial después del verbo |
| Partículas evidenciales | `zi`, `mar`, `tho` |
| Tiempo pasado | Partícula inicial `ʔoka` |
| Tiempo futuro | Partícula inicial `venu` |
| Negación | Partícula `ne` antes del verbo |
| Plural | Los sustantivos no presentan marca de plural |
| Cantidad | Se expresa mediante numerales |
| Preguntas | El interrogativo se ubica al final |
| Preguntas de sí/no | El verbo utiliza el prefijo `ʔa-` |
| Posesión | El poseedor aparece después del elemento poseído |
| Artículos | No utiliza artículos |

Las reglas anteriores constituyen la referencia lingüística del proyecto. La generación y validación deben respetar las estructuras correspondientes a cada idioma.

---

## 5. Arquitectura del sistema

AXIOS está organizado en módulos que separan las responsabilidades del procesamiento lingüístico, la generación de traducciones y el almacenamiento de información.

### 5.1. Flujo general de procesamiento

El procesamiento de una entrada sigue conceptualmente estas etapas:

1. Recepción de la oración en español.
2. Normalización del texto.
3. Análisis léxico y generación de tokens.
4. Corrección de palabras desconocidas cuando corresponde.
5. Análisis morfológico.
6. Análisis sintáctico.
7. Construcción de la representación intermedia.
8. Generación de Kethari.
9. Generación de Ozh.
10. Validación de las traducciones.
11. Almacenamiento de los resultados en SQLite.
12. Presentación de los resultados al usuario.

### 5.2. Descripción de los módulos

**Normalization**

Se encarga de preparar el texto de entrada mediante procesos de normalización.

**Lexical**

Contiene el analizador léxico y las estructuras utilizadas para representar los tokens.

**Correction**

Implementa los mecanismos de corrección ortográfica y el cálculo de distancia de Levenshtein.

**Morphology**

Analiza las formas morfológicas del español y utiliza reglas para reconocer información verbal.

**Syntax**

Contiene el analizador sintáctico y las estructuras necesarias para construir la representación intermedia.

**Translation**

Contiene los generadores y validadores de las lenguas Kethari y Ozh.

**Storage**

Administra la conexión con SQLite, la creación del esquema, los repositorios y la carga de información inicial.

**Axios**

Contiene el punto de entrada del programa y la interfaz de línea de comandos.

---

## 6. Tecnologías y herramientas

| Tecnología | Utilización |
|---|---|
| Swift | Lenguaje principal de desarrollo |
| Swift Package Manager | Administración y compilación del proyecto |
| SQLite | Persistencia de información |
| CSQLite | Integración de SQLite con Swift |
| XCTest | Pruebas automatizadas |
| Git | Control de versiones |
| GitHub | Repositorio remoto |
| Ubuntu / WSL2 | Entorno de desarrollo |

El proyecto utiliza implementaciones propias de los mecanismos centrales de procesamiento lingüístico.

No depende de servicios externos de traducción ni de bibliotecas de procesamiento de lenguaje natural para ejecutar el proceso principal.

---

## 7. Organización del repositorio

La estructura principal del proyecto es:

```text
AXIOS/
├── Package.swift
├── README.md
├── Sources/
│   ├── Axios/
│   │   └── Axios.swift
│   ├── AxiosCore/
│   │   ├── Correction/
│   │   ├── Lexical/
│   │   ├── Morphology/
│   │   ├── Normalization/
│   │   ├── Resources/
│   │   │   ├── grammar/
│   │   │   ├── lexicon/
│   │   │   └── signals/
│   │   ├── Storage/
│   │   ├── Syntax/
│   │   └── Translation/
│   └── CSQLite/
├── Tests/
│   └── AxiosTests/
├── data/
│   ├── schema.sql
│   ├── axios.db
│   └── seed/
│       ├── lexicon.csv
│       ├── numerals.csv
│       ├── signals.txt
│       └── spanish_morphology_rules.sql
└── docs/
    ├── BITACORA.md
    └── MEMORIA.md
```

### Descripción de los módulos y directorios

- **Axios:** contiene la interfaz de línea de comandos.
- **Normalization:** contiene el normalizador de entradas.
- **Lexical:** implementa el análisis léxico y los tokens.
- **Correction:** contiene los mecanismos de corrección ortográfica.
- **Morphology:** analiza las formas morfológicas del español.
- **Syntax:** contiene el analizador sintáctico y la representación intermedia.
- **Translation:** contiene los generadores y validadores de Kethari y Ozh.
- **Storage:** administra la base de datos y el acceso a la información.
- **Resources:** contiene recursos gramaticales, léxicos y de señales.
- **Tests:** agrupa las pruebas automáticas del proyecto.
- **data:** contiene el esquema, la base de datos y los datos iniciales.
- **docs:** contiene la documentación del desarrollo.

---

## 8. Base de datos

AXIOS utiliza SQLite para almacenar la información necesaria para el funcionamiento del sistema.

El esquema se encuentra en:

```text
data/schema.sql
```

La base de datos de trabajo se encuentra en:

```text
data/axios.db
```

### 8.1. Principales tablas

| Tabla | Responsabilidad |
|---|---|
| `lexicon_versions` | Registra las versiones del léxico. |
| `lexicon_entries` | Almacena las entradas léxicas y su información lingüística. |
| `signals` | Almacena las señales recibidas y sus interpretaciones. |
| `questions` | Registra las preguntas ingresadas al sistema. |
| `corrections` | Almacena las correcciones realizadas. |
| `translations` | Registra las traducciones generadas. |
| `validations` | Almacena los resultados de validación. |
| `lexicon_changes` | Registra modificaciones del léxico. |
| `numerals` | Almacena representaciones numéricas por idioma y versión. |
| `language_rules` | Almacena reglas lingüísticas de Kethari y Ozh. |
| `spanish_morphology_rules` | Almacena reglas para el análisis morfológico del español. |

### 8.2. Versionamiento del léxico

El sistema contempla el manejo de versiones del léxico para conservar información sobre los significados registrados y sus modificaciones.

Las entradas se relacionan con versiones y permiten registrar información temporal mediante campos como `valid_from` y `valid_until`.

La tabla `lexicon_changes` permite registrar cambios de significado y sus respectivas razones.

### 8.3. Persistencia

La información se administra mediante repositorios y operaciones sobre SQLite.

Entre las responsabilidades de almacenamiento se encuentran:

- Consultar entradas léxicas.
- Registrar y consultar señales.
- Cargar información inicial.
- Registrar preguntas y traducciones.
- Consultar el historial.
- Almacenar resultados de validación.
- Consultar reglas morfológicas y numerales.

---

## 9. Instalación y ejecución

### 9.1. Requisitos

Para ejecutar el proyecto se requiere:

- Swift 6.4.3 (versión utilizada y verificada durante el desarrollo).
- Swift Package Manager.
- SQLite.
- Las herramientas de desarrollo necesarias para compilar el módulo CSQLite.
- Git para clonar el repositorio.

### 9.2. Clonar el repositorio

```bash
git clone https://github.com/Dajumaks/AXIOS.git
```

Ingresar al directorio:

```bash
cd AXIOS
```

### 9.3. Compilar el proyecto

```bash
swift build
```

Este comando compila los módulos del proyecto y verifica que sus dependencias puedan resolverse correctamente.

### 9.4. Ejecutar las pruebas

```bash
swift test
```

Este comando ejecuta las pruebas automatizadas definidas en el proyecto.

### 9.5. Ejecutar AXIOS

```bash
swift run Axios
```

El comando anterior muestra la ayuda y los comandos disponibles en la interfaz de línea de comandos.

---

## 10. Comandos disponibles

AXIOS ofrece una interfaz de línea de comandos para realizar traducciones, consultar señales, cargar información y revisar el historial almacenado.

### 10.1. Mostrar la ayuda

Para consultar los comandos disponibles:

```bash
swift run Axios
```

### 10.2. Traducir una oración

Permite ingresar una oración en español para que AXIOS realice su análisis y genere las traducciones correspondientes a Kethari y Ozh.

```bash
swift run Axios traducir "Nosotros queremos paz"
```

En una ejecución verificada, Kethari generó `anul parn thal` con estado completo. Ozh quedó incompleta porque no se proporcionó una partícula evidencial respaldada (`zi`, `mar` o `tho`). Cada idioma presenta su propio resultado de validación y no se garantiza que ambas traducciones estén completas.

### 10.3. Cargar señales

Permite incorporar señales desde un archivo externo, sin necesidad de modificar ni recompilar el código fuente.

```bash
swift run Axios cargar data/seed/signals.txt
```

El archivo debe utilizar el siguiente formato:

```text
dia|idioma|transcripcion|interpretacion
```

Cada señal debe estar registrada en una línea independiente.

### 10.4. Consultar señales

Muestra las señales que se encuentran almacenadas en SQLite, incluyendo el día, idioma, transcripción e interpretación.

```bash
swift run Axios senales
```

### 10.5. Consultar historial

Permite consultar las preguntas y traducciones almacenadas en la base de datos.

Para consultar el historial completo:

```bash
swift run Axios historial
```

Para consultar los registros desde una fecha determinada:

```bash
swift run Axios historial desde 2026-12-01
```

La fecha debe utilizar el formato `AAAA-MM-DD`.

### 10.6. Consultar una palabra

Permite buscar una palabra en el léxico almacenado en la base de datos.

```bash
swift run Axios palabra paz
```

---

## 11. Pruebas automatizadas

AXIOS cuenta con un conjunto de pruebas automatizadas implementadas mediante XCTest y Swift Testing.

Las pruebas permiten verificar el comportamiento de los diferentes módulos del sistema y detectar errores durante el desarrollo.

### 11.1. Ejecutar las pruebas

Desde el directorio raíz del proyecto:

```bash
swift test
```

### 11.2. Módulos evaluados

Entre los componentes que cuentan con pruebas se encuentran:

- Normalización del español.
- Análisis léxico.
- Corrección ortográfica.
- Distancia de Levenshtein.
- Análisis morfológico.
- Análisis sintáctico.
- Representación intermedia.
- Acceso y almacenamiento en SQLite.
- Consulta de señales.
- Generación de Kethari y Ozh.
- Validación de traducciones.
- Integración de componentes de traducción.

### 11.3. Pruebas de traducción

El proyecto incluye una prueba de integración denominada:

```text
testTreintaParesDeTraduccionConLexicoRegistrado
```

Esta prueba trabaja con 30 pares de entrada y traducción esperada utilizando el léxico registrado.

Es importante distinguir esta verificación de una prueba completa de extremo a extremo: la prueba indicada evalúa la generación con el léxico registrado y no demuestra por sí sola que los 30 casos atraviesen todos los componentes desde la interfaz de comandos hasta el almacenamiento.

### 11.4. Resultado de ejecución registrado

En la ejecución completa registrada el 4 de diciembre de 2026 se obtuvo:

| Suite de pruebas | Resultado |
|---|---:|
| XCTest | 46 pruebas aprobadas |
| Swift Testing | 24 pruebas aprobadas |
| **Total** | **70 pruebas aprobadas** |
| Fallos | **0** |

Este resultado corresponde a la ejecución registrada durante el desarrollo y puede variar si se realizan modificaciones posteriores.

---

## 12. Criterios de traducción y validación

AXIOS contempla reglas lingüísticas específicas para cada idioma de destino.

La generación de traducciones debe considerar la información disponible en el léxico, las reglas lingüísticas y la estructura reconocida durante el análisis.

### 12.1. Palabras desconocidas

El sistema incorpora mecanismos de corrección ortográfica para identificar posibles errores en las palabras ingresadas.

La distancia de Levenshtein permite calcular la diferencia entre cadenas y apoyar la identificación de posibles correcciones.

Una sugerencia ortográfica no equivale automáticamente a una traducción válida. La información debe estar respaldada por los recursos lingüísticos disponibles.

### 12.2. Validación independiente

El proyecto contiene validadores para Kethari y Ozh.

Estos componentes comprueban condiciones lingüísticas de las traducciones generadas, de acuerdo con las reglas implementadas para cada idioma.

La validación contempla aspectos como:

- Orden de los elementos.
- Estructura de las oraciones.
- Uso de marcas temporales.
- Negación.
- Elementos interrogativos.
- Características morfológicas.

Los validadores representan una capa de comprobación posterior a la generación. Su alcance depende de las reglas implementadas y no debe interpretarse como una cobertura completa de todas las construcciones posibles de las lenguas.

### 12.3. Registro de resultados

Las traducciones y sus resultados de validación pueden almacenarse en SQLite para permitir su consulta posterior.

---

## 13. Documentación del proyecto

La documentación se encuentra en el directorio `docs/`.

### 13.1. Bitácora de desarrollo

Archivo:

```text
docs/BITACORA.md
```

Contiene el registro cronológico de las actividades realizadas durante el desarrollo, incluyendo:

- Cambios implementados.
- Decisiones técnicas.
- Problemas encontrados.
- Correcciones realizadas.
- Pruebas ejecutadas.
- Resultados obtenidos.

La bitácora debe reflejar los avances reales del proyecto y las fechas en que se realizaron.

### 13.2. Memoria técnica

Archivo:

```text
docs/MEMORIA.md
```

Documenta los fundamentos y las decisiones técnicas del sistema, incluyendo:

- Arquitectura.
- Diseño de los módulos.
- Procesamiento lingüístico.
- Gramática.
- Representación intermedia.
- Modelo de datos.
- Reglas de traducción.
- Validadores.
- Pruebas.
- Limitaciones.
- Uso de herramientas de inteligencia artificial.

---

## 14. Alcance y limitaciones

AXIOS es un proyecto académico desarrollado para aplicar conceptos de procesadores de lenguaje mediante la construcción de un sistema modular.

Su alcance depende de las reglas gramaticales, el léxico y los recursos lingüísticos disponibles.

Por esta razón, no se debe asumir que cualquier oración del español puede traducirse correctamente.

Entre las consideraciones y limitaciones del sistema se encuentran:

- La cobertura lingüística depende de las palabras y reglas registradas.
- Las estructuras sintácticas reconocidas están delimitadas por la gramática implementada.
- Las formas verbales dependen de las reglas morfológicas disponibles.
- La generación en Ozh requiere respetar la estructura evidencial de esta lengua.
- Los validadores comprueban las condiciones que tienen implementadas, pero no sustituyen un análisis lingüístico completo.
- La corrección ortográfica puede proponer alternativas, pero no garantiza por sí sola que una palabra tenga una traducción registrada.
- La calidad de los resultados depende de la información disponible en la base de datos y los recursos lingüísticos.

Estas limitaciones hacen parte del alcance técnico del desarrollo y permiten identificar posibles mejoras futuras.

---

## 15. Autoría

**Josué Daniel Castaño Montoya**

Estudiante de Ingeniería de Sistemas  
Universidad Autónoma de Manizales  
Asignatura: Procesadores de Lenguaje  
2026

Proyecto académico: **AXIOS**

Repositorio:

https://github.com/Dajumaks/AXIOS.git

---

**AXIOS — Sistema de análisis y traducción de español a Kethari y Ozh.**