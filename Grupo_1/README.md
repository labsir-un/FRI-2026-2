# Reto 2 – Tending de máquina CNC con RobotStudio

**Robótica Industrial 2026-II – Proyecto Final: Automatización de Procesos Industriales en RobotStudio**
Universidad Nacional de Colombia

| | |
|---|---|
| **Integrantes** | Jimena Barajas Fajardo · Iván Tunjano López · Mateo Vargas Riveros |
| **Profesores** | Pedro Cárdenas |
| **Curso** | Robótica Industrial – 2026-II |
| **Robot** | ABB IRB 1600-10/1.45 con controlador virtual IRC5 (RobotWare 6.16.03) |
| **Software** | RobotStudio 2025 |
| **Video** | https://drive.google.com/file/d/1nLoKs-EMGtPOUjcB0CyvdSCmG4Eky39p/view?usp=sharing |
| **Estación (Pack and Go)** | ![PacK_and_Go](docs/Proyecto.rspag)|

---

## Contenido

1. [Descripción de la solución](#1-descripción-de-la-solución)
2. [Selección del robot](#2-selección-del-robot)
3. [Alistamiento de la celda](#3-alistamiento-de-la-celda)
4. [Herramienta (gripper)](#4-herramienta-gripper)
5. [Componentes inteligentes y señales](#5-componentes-inteligentes-y-señales)
6. [Diagrama de flujo](#6-diagrama-de-flujo)
7. [Código RAPID comentado](#7-código-rapid-comentado)
8. [Interfaz gráfica (HMI)](#8-interfaz-gráfica-hmi)
9. [Tiempo de ciclo y comparación con el tiempo manual](#9-tiempo-de-ciclo-y-comparación-con-el-tiempo-manual)
10. [Bitácora: dificultades y aprendizajes](#10-bitácora-dificultades-y-aprendizajes)
11. [Cómo abrir y simular la estación](#11-cómo-abrir-y-simular-la-estación)
12. [Estructura del repositorio](#12-estructura-del-repositorio)

---

## 1. Descripción de la solución

La celda automatiza la alimentación (*tending*) de un router CNC:

1. Llegan cilindros de material por una **banda de material**. Un sensor al final de la banda la detiene y le avisa al robot.
2. El robot toma el cilindro, **abre la puerta deslizante** de la CNC empujando la manija, **deja el cilindro en la cama** y **cierra la puerta**.
3. Espera el **mecanizado**, simulado con una espera configurable desde la interfaz (180 s por defecto).
4. Abre la puerta, **retira la pieza**, cierra y la deja en la siguiente posición libre de una **bandeja de salida de 2 × 3** (A1 a B3).
5. La bandeja llega y se va por una **banda de bandejas**. Cuando se llena, el robot la hace salir y entra una vacía.
6. El ciclo se **inicia, pausa y detiene** desde una interfaz en el FlexPendant, que muestra el estado de la CNC, la bandeja, las señales y los contadores.

![Estación](docs/img/estacion.png)


---

## 2. Selección del robot

Se eligió el **ABB IRB 1600-10/1.45**:

| Criterio | Valor | Justificación |
|---|---|---|
| Carga útil | 10 kg | El cilindro es pequeño (< 1 kg) y el gripper es liviano. Sobra capacidad y el robot puede moverse rápido. |
| Alcance | 1,45 m | Cubre las tres zonas de trabajo (banda de material, interior de la CNC y bandeja) sin eje externo. |
| Tamaño | Compacto | Celda pequeña. El robot va en el centro, entre las dos bandas y la CNC. |

El alcance fue la restricción más importante. La cama de la CNC quedó cerca del límite, en X ≈ 925 mm. Por eso la máquina se ubicó de modo que el robot entra por la abertura de la puerta con el brazo casi extendido (ver la [bitácora](#10-bitácora-dificultades-y-aprendizajes)).

---

## 3. Alistamiento de la celda

### 3.1 Elementos modelados

| Elemento | Descripción |
|---|---|
| **Banda de material** | Banda con generador de cilindros (Source), cola y movimiento lineal. Al final tiene un sensor de plano que la detiene. |
| **Cilindro** | Pieza de trabajo pequeña. Es la plantilla que copia la banda. |
| **Router CNC** | Gabinete con cama interna y **puerta frontal deslizante** sobre un riel. La puerta no tiene motor ni sensores: el robot la mueve y el programa lleva su estado. |
| **Puerta** | Componente independiente que el robot arrastra al empujar la manija. Su recorrido es de 480 mm. |
| **Banda de bandejas** | Banda con generador de bandejas, posición de llenado detectada por un sensor y zona de salida. |
| **Bandeja 2 × 3** | Seis posiciones, A1–A3 y B1–B3, separadas 100 mm. |

### 3.2 Objetos de trabajo

Cada banda, máquina y contenedor tiene su propio objeto de trabajo. Así, si se mueve un elemento de la celda, basta con corregir su `wobj`.

| Objeto de trabajo | Origen (mm, coordenadas mundo) | Referencia |
|---|---|---|
| `wobjBandaMat` | (350, 750, 750) | Centro del cilindro detenido al final de la banda |
| `wobjCNC` | (925, −225, 800) | Zona delantera de la cama de la CNC |
| `wobjPuerta` | (657.5, −455, 1030) | Centro de la manija con la puerta cerrada |
| `wobjBandeja` | (250, −850, 770) | Centro de la posición A1 de la bandeja |

### 3.3 Posiciones calculadas con `Offs`

Las posiciones **no se enseñaron una por una**. Hay un solo punto base por zona (`pCil`, `pCama`, `pPuerta`, `pA1`) y el resto se calcula con `Offs`:

- **Aproximaciones:** `Offs(p, 0, 0, 150)`, 150 mm sobre el punto.
- **Bandeja:** cada posición se calcula a partir de A1 con la fila y la columna:
  ```rapid
  nFila := nPosBandeja DIV 3;      ! 0 = fila A, 1 = fila B
  nCol  := nPosBandeja MOD 3;      ! 0, 1, 2
  MoveL Offs(pA1, -nPaso*nFila, nPaso*nCol, 0), v100, fine, tGripper\WObj:=wobjBandeja;
  ```
- **Puerta:** apertura y cierre con desplazamientos en Y respecto a la manija (`nRecorrido = 480 mm`).

---

## 4. Herramienta (gripper)

![Gripper](docs/img/gripper.png)

| Propiedad | Valor |
|---|---|
| Nombre en RAPID | `tGripper` |
| TCP | `[0, 0, 130]` mm desde la brida, entre los dedos. Orientación igual a la de la brida. |
| Masa / CdG | 1 kg, CdG a 50 mm. Son valores simbólicos. |
| Orientación de trabajo | Apuntando hacia abajo, cuaternión `[0, 0, 1, 0]` |

```rapid
PERS tooldata tGripper:=[TRUE,[[0,0,130],[1,0,0,0]],[1,[0,0,50],[1,0,0,0],0,0,0]];
```

### Funcionamiento en la simulación (componente `SC_Gripper`)

- Un **LineSensor** montado en el gripper atraviesa la zona entre los dedos, de 30 mm por encima a 30 mm por debajo del TCP, con radio 3 mm. Detecta qué pieza hay entre los dedos.
- Cuando `doGripper = 1`, el **Attacher** pega la pieza detectada (`SensedPart`) al gripper.
- Cuando `doGripper = 0`, una compuerta **NOT** activa el **Detacher**, que suelta la pieza conservando su posición (*KeepPosition*).

### Manejo de la puerta (componente `SC_puerta`)

Un solo gripper no puede sostener la pieza y la manija al mismo tiempo. Por eso la puerta se **empuja con el costado del gripper**. Así se puede abrir y cerrar con o sin pieza en la mano.

- Cuando `doPuerta = 1`, un Attacher pega el componente `Puerta` al gripper mientras se empuja.
- Cuando `doPuerta = 0`, el Detacher la suelta en su nueva posición.
- El movimiento es **MoveL a v100**, con orientación constante y **zona `fine` en los extremos**, como pide el enunciado.

---

## 5. Componentes inteligentes y señales

### 5.1 Banda de material (`SmartComponent_1`)

| Bloque | Función |
|---|---|
| `Source_2` | Crea una copia del cilindro en (−1050, 750, 750). *Transient*: las copias se borran al reiniciar la simulación. |
| `Queue` | Agrupa las piezas que viajan por la banda. |
| `LinearMover` | Mueve la cola en dirección +X a 300 mm/s. |
| `PlaneSensor` | Detecta el cilindro al final de la banda. Detiene la cola y activa `PiezaEnPosicion`. |

Enlace de propiedades: `Source_2.Copy → Queue.Back`.

### 5.2 Banda de bandejas (`SC_Banda_bandejas`)

| Bloque | Función |
|---|---|
| `Source_3` | Crea una bandeja en (−1050, −900, 750). |
| `Q_entrada` + `Mover_entrada` | Llevan la bandeja vacía hasta la posición de llenado. |
| `PS_llenado` | Sensor de plano en la posición de llenado. Detiene la bandeja y activa `BandejaEnPosicion`. |
| `Q_salida` + `Mover_salida` | Al recibir `Salir`, sacan la bandeja llena de la celda. |
| `PS_fin` | Sensor al final de la banda de salida. |

Enlaces: `Source_3.Copy → Q_entrada.Back` y `PS_llenado.SensedPart → Q_salida.Back`.

### 5.3 Señales del controlador y lógica de estación

| Señal | Tipo | Conectada a | Función |
|---|---|---|---|
| `doGenerarCil` | DO | `SmartComponent_1.Generar` | Pide un cilindro nuevo |
| `doGenerarBandeja` | DO | `SC_Banda_bandejas.Generar` | Pide una bandeja vacía |
| `doSalirBandeja` | DO | `SC_Banda_bandejas.Salir` | Saca la bandeja llena |
| `doGripper` | DO | `SC_Gripper.cerrar` | Cierra/abre el gripper (Attacher/Detacher) |
| `doPuerta` | DO | `SC_puerta.Agarrar` | Arrastra la puerta mientras el robot la empuja |
| `diCilEnPos` | DI | `SmartComponent_1.PiezaEnPosicion` | Hay un cilindro listo para tomar |
| `diBandejaEnPos` | DI | `SC_Banda_bandejas.BandejaEnPosicion` | Hay una bandeja en posición de llenado |

![Lógica](docs/img/logica_estacion.png)

---

## 6. Diagrama de flujo

```mermaid
flowchart TD
    A([Inicio: main]) --> B[rInicializar<br/>ConfJ/ConfL Off, gripper abierto,<br/>robot a Home, pide bandeja y cilindro,<br/>bMarcha = FALSE]
    B --> C{¿bReiniciar?}
    C -- Sí --> C1[Contadores a 0] --> D
    C -- No --> D{¿bIrHome?}
    D -- Sí --> D1[MoveAbsJ jHome] --> E
    D -- No --> E{¿bMarcha?}
    E -- No --> P[Panel HMI en espera<br/>Iniciar · Pausar · Detener · Home · Tiempo] --> C
    E -- Sí --> F[rTomarCilindro<br/>espera diCilEnPos, baja, cierra gripper,<br/>sube y pide el siguiente cilindro]
    F --> G[rAbrirPuerta<br/>empuja la manija +480 mm con MoveL v100 fine]
    G --> H[rDejarEnCNC<br/>entra por la abertura y suelta en la cama]
    H --> I[rCerrarPuerta<br/>empuja la manija −480 mm]
    I --> J[Mecanizado: cuenta regresiva de nTiempoMec<br/>panel refrescado cada 1 s, permite pausar]
    J --> K[rAbrirPuerta]
    K --> L[rTomarDeCNC<br/>entra, cierra gripper, sale]
    L --> M[rCerrarPuerta]
    M --> N[rDejarEnBandeja<br/>posición con Offs desde A1]
    N --> O{¿Bandeja llena?<br/>nPosBandeja = 6}
    O -- Sí --> O1[rCambiarBandeja<br/>sale la llena, entra una vacía] --> Q
    O -- No --> Q[Home, guarda tiempo de ciclo,<br/>nPiezas + 1]
    Q --> R[Panel HMI 2 s<br/>atiende Pausar / Detener]
    R --> C
```

| Etapa | Descripción |
|---|---|
| **Inicialización** | Deja la celda en un estado conocido: robot en Home, gripper abierto, puerta libre, una bandeja vacía en posición y un cilindro en camino. El ciclo no arranca hasta pulsar **Iniciar**. |
| **Tomar cilindro** | Espera la señal del sensor de la banda, se aproxima desde arriba y baja lento (v100, `fine`). Cierra el gripper y sube. En ese momento pide el siguiente cilindro, para que llegue mientras la CNC trabaja. |
| **Abrir / cerrar puerta** | Se ubica al lado de la manija, activa `doPuerta` y la empuja en línea recta 480 mm, a baja velocidad, con orientación constante y `fine` en los extremos. La variable `bPuertaAbierta` evita abrir dos veces o cerrar una puerta cerrada. |
| **Cargar / descargar CNC** | Entra por la abertura en tres tramos: aproximación lejana, entrada horizontal y bajada a la cama. Sale por el mismo camino. |
| **Mecanizado** | Espera de `nTiempoMec` segundos, medida con un reloj. La interfaz muestra los segundos restantes. |
| **Dejar en bandeja** | Calcula la posición con `Offs` a partir de A1 y suelta la pieza. Si la bandeja queda llena, la cambia. |
| **Fin de ciclo** | Vuelve a Home, guarda el tiempo de ciclo, suma una pieza y deja la interfaz 2 s para pausar o detener. |

---

## 7. Código RAPID comentado

El código completo está en [`MainModule`](docs/MainModule.mod). Es un solo módulo con los siguientes procedimientos:

| Procedimiento | Qué hace |
|---|---|
| `main` | Bucle principal. Atiende los pedidos de la interfaz (reiniciar contadores, ir a Home) y ejecuta un ciclo si `bMarcha` es TRUE. Si no, muestra el panel en espera. |
| `rInicializar` | Prepara la celda al arrancar: `ConfJ\Off` / `ConfL\Off`, salidas en 0, Home, pide una bandeja y espera a que llegue, y pide un cilindro. |
| `rCiclo` | Secuencia completa de una pieza. Mide el tiempo con `ClkStart/ClkRead` y hace la cuenta regresiva del mecanizado. |
| `rTomarCilindro` | Toma el cilindro de la banda de material. |
| `rAbrirPuerta` / `rCerrarPuerta` | Empujan la manija con MoveL lento y llevan el estado en `bPuertaAbierta`. |
| `rDejarEnCNC` / `rTomarDeCNC` | Cargan y descargan la cama de la CNC. |
| `rDejarEnBandeja` | Calcula la posición con `Offs` (fila con `DIV`, columna con `MOD`) y deja la pieza. |
| `rCambiarBandeja` | Pulsa `doSalirBandeja`, espera que salga, pide otra bandeja y espera que llegue. |
| `rActualizarBandeja` | Actualiza los indicadores A1–B3 y la siguiente posición libre. |
| `rPausa` | Detiene el robot entre etapas mientras la interfaz pida pausa. |
| `rPanel` / `rLineasPanel` | Interfaz de operador en el FlexPendant (ver la [sección 8](#8-interfaz-gráfica-hmi)). |

### 7.1 Decisiones de programación

- **Paso por Home entre etapas (`MoveAbsJ jHome`).** Con `ConfJ\Off` el controlador puede escoger una configuración "volteada" del brazo (J1 ≈ 178°), que causaba el error 50027 *Eje fuera de rango*. Al empezar cada etapa desde una posición articular conocida, el robot siempre llega con la misma configuración.
- **Velocidades según la Tabla 1 del enunciado:**
  - `v1000` en vacío o con el cilindro (carga liviana).
  - `v100` en aproximaciones, toma, entrega y puerta, con zona `fine`.
  - `v200`–`v500` en las retiradas.
  - Zonas `z10`–`z50` en los tramos libres, para no frenar en cada punto.
- **El cilindro se pide por adelantado.** Se pide apenas el robot toma el anterior, así llega mientras la CNC trabaja y no hay que esperarlo.
- **Estado de la puerta en el programa.** La puerta no tiene sensores, así que el programa recuerda si quedó abierta o cerrada (`PERS bool bPuertaAbierta`).

### 7.2 Fragmentos clave

**Apertura de la puerta** (MoveL lento, orientación constante, `fine` en los extremos):

```rapid
PROC rAbrirPuerta()
    IF bPuertaAbierta RETURN;                         ! ya está abierta
    MoveAbsJ jHome,v1000,z100,tGripper;
    MoveJ Offs(pPuerta,-150,-50,0),v1000,z50,tGripper\WObj:=wobjPuerta;   ! frente a la manija
    MoveL Offs(pPuerta,0,-50,0),v100,fine,tGripper\WObj:=wobjPuerta;      ! contacto lateral
    SetDO doPuerta,1;                                 ! la puerta se mueve con el gripper
    WaitTime 0.2;
    MoveL Offs(pPuerta,0,nRecorrido-50,0),v100,fine,tGripper\WObj:=wobjPuerta;  ! empuja 480 mm
    SetDO doPuerta,0;                                 ! suelta la puerta
    WaitTime 0.2;
    MoveL Offs(pPuerta,-150,nRecorrido-50,0),v200,z20,tGripper\WObj:=wobjPuerta; ! se retira
    bPuertaAbierta:=TRUE;
ENDPROC
```

**Mecanizado con cuenta regresiva y pausa:**

```rapid
nRestante:=nTiempoMec;
ClkReset relojMec;
ClkStart relojMec;
WHILE ClkRead(relojMec)<nTiempoMec DO
    nRestante:=nTiempoMec-Trunc(ClkRead(relojMec));
    rPanel\nMax:=1;                  ! refresca la interfaz cada segundo
    IF bPausa THEN
        ClkStop relojMec;            ! la pausa no consume tiempo de mecanizado
        rPausa;
        ClkStart relojMec;
    ENDIF
ENDWHILE
```

**Cambio de bandeja:**

```rapid
PROC rCambiarBandeja()
    PulseDO\PLength:=0.2,doSalirBandeja;      ! sale la bandeja llena
    WaitDI diBandejaEnPos,0;
    PulseDO\PLength:=0.2,doGenerarBandeja;    ! entra una vacía
    WaitDI diBandejaEnPos,1;
    nPosBandeja:=0;
    nBandejas:=nBandejas+1;
    rActualizarBandeja;
ENDPROC
```

---

## 8. Interfaz gráfica (HMI)

La interfaz se hizo en **ScreenMaker** y se instaló en el FlexPendant del controlador como la aplicación **Reto CNC**. Es una sola pantalla con el control del ciclo, el estado de la CNC, el estado de la bandeja, las señales del proceso y los contadores.

![HMI en ScreenMaker](docs/img/HMI.jpeg)

### 8.1 Distribución de la pantalla

| Zona | Elementos |
|---|---|
| Encabezado | Título del reto y **ESTADO** del ciclo (DETENIDO, RUN, WAIT, PAUSA, HOME) |
| Parámetro | **Mecanizado [s] (1-600)**: tiempo de fresado editable con las flechas o el teclado (180 s por defecto) |
| Bandeja de salida 2 × 3 | Indicadores **A1, A2, A3, B1, B2, B3** y la **Siguiente** posición libre |
| Estado de la CNC | Indicadores **Puerta abierta** y **Mecanizando**, y los segundos **Restante [s]** del mecanizado |
| Contadores | **Piezas**, **Bandejas** completadas y tiempo del último **Ciclo [s]** |
| Señales del proceso | **Cilindro listo**, **Bandeja lista** y **Gripper** |
| Botones | **INICIAR**, **PAUSAR**, **DETENER** e **IR A HOME** |
| Nota al operador | "Pausa por etapa. Detener/Home al completar pieza." |

### 8.2 Enlace de cada control con el programa

La pantalla no tiene lógica propia. Cada control está enlazado a una variable `PERS` del módulo `MainModule` (tarea `T_ROB1`) o a una señal del controlador:

| Control | Tipo de control | Enlazado a | Lectura / escritura |
|---|---|---|---|
| INICIAR | Botón | `bMarcha := TRUE`, `bPausa := FALSE` | Escribe |
| PAUSAR | Botón | `bPausa := TRUE` | Escribe |
| DETENER | Botón | `bMarcha := FALSE` | Escribe |
| IR A HOME | Botón | `bIrHome := TRUE` | Escribe |
| Mecanizado [s] | Editor numérico (1–600) | `nTiempoMec` | Lee y escribe |
| ESTADO | Texto | `sEstado` | Lee |
| A1 … B3 | LED | `bA1` … `bB3` | Lee |
| Siguiente | Texto | `sSiguiente` | Lee |
| Puerta abierta / Mecanizando | LED | `bPuertaAbierta`, `bMecanizando` | Lee |
| Restante [s] | Número | `nRestante` | Lee |
| Piezas / Bandejas / Ciclo [s] | Número | `nPiezas`, `nBandejas`, `nCiclo` | Lee |
| Cilindro listo / Bandeja lista | LED | `diCilEnPos`, `diBandejaEnPos` | Lee |
| Gripper | LED | `doGripper` | Lee |

### 8.3 Cómo responde el programa

- **Iniciar:** `main` revisa `bMarcha` en cada vuelta. Cuando es TRUE ejecuta `rCiclo`, una pieza completa, y vuelve a revisar. Con `bMarcha = FALSE` el robot queda quieto en Home con `ESTADO: DETENIDO`.
- **Pausar:** entre etapas (tomar cilindro, abrir puerta, dejar en la CNC, etc.) se llama a `rPausa`. Si `bPausa` está activa, el robot espera ahí con `ESTADO: PAUSA` hasta que se pulse **INICIAR**. Así nunca se detiene a mitad de una operación, por ejemplo empujando la puerta. Durante el mecanizado la pausa también congela la cuenta regresiva: el reloj `relojMec` se detiene y no se pierde tiempo de fresado.
- **Detener:** el robot termina la pieza que está haciendo y no empieza otra. Así la puerta siempre queda cerrada y la bandeja en un estado conocido.
- **Ir a Home:** se atiende con el ciclo detenido. El robot va a `jHome` y la petición se borra.
- **Tiempo de mecanizado:** el valor de `nTiempoMec` se lee al empezar cada mecanizado, así que un cambio vale desde la siguiente pieza.
- **Actualización:** los datos de la bandeja y los contadores se actualizan **después de cada pieza**, como pide el enunciado. La cuenta regresiva se actualiza cada segundo mientras la CNC trabaja.

Como la pantalla de ScreenMaker atiende los botones a través de las variables `PERS`, el procedimiento `rPanel` del programa solo hace una espera corta (`WaitTime 0.1`) para no bloquear la tarea.

---

## 9. Tiempo de ciclo y comparación con el tiempo manual

### 9.1 Tiempo de ciclo simulado

El programa mide cada ciclo con un reloj (`ClkStart` al tomar el cilindro, `ClkStop` al volver a Home después de dejarlo en la bandeja) y lo muestra en el FlexPendant y en la interfaz.

| Medición | Valor |
|---|---|
| Ciclos medidos con mecanizado de 5 s | 55,6 – 60,8 s (piezas 4 a 8) |
| Tiempo de manipulación del robot (sin mecanizado) | ≈ 51 – 56 s |
| **Ciclo con mecanizado de 180 s** | **≈ 231 – 236 s (≈ 3 min 53 s)** |
| Bandeja completa (6 piezas) | ≈ 23 min |


### 9.2 Estimación del tiempo manual

Estimación propia de un operario haciendo la misma secuencia en una celda de este tamaño:

| Actividad | Tiempo estimado |
|---|---|
| Tomar el cilindro de la banda | 4 s |
| Caminar a la CNC y abrir la puerta | 6 s |
| Ubicar y fijar el cilindro en la cama | 8 s |
| Cerrar la puerta e iniciar el programa | 5 s |
| Mecanizado | 180 s |
| Abrir la puerta y retirar la pieza | 8 s |
| Cerrar la puerta | 3 s |
| Caminar a la bandeja y dejar la pieza en orden | 8 s |
| Cambiar la bandeja llena (prorrateado, 1 de cada 6) | 5 s |
| Pausas, verificación visual y fatiga (≈ 15 %) | 7 s |
| **Total por pieza** | **≈ 234 s (≈ 3 min 54 s)** |

### 9.3 Comparación y análisis

- **Por ciclo, los tiempos son parecidos.** El mecanizado (180 s) domina el ciclo, así que la manipulación (≈ 54 s del robot frente a ≈ 54 s del operario) pesa poco en el total.
- **La ventaja del robot no está en un ciclo aislado:**
  - Mantiene el mismo tiempo pieza tras pieza, sin fatiga y en jornadas continuas.
  - Repite la posición en la cama siempre igual, lo que mejora la calidad del mecanizado.
  - Saca al operario de la zona de la máquina: virutas, refrigerante y puerta en movimiento.
- **El tiempo del robot se puede reducir:**
  - Quitando pasos por Home redundantes, que se pusieron para asegurar la configuración del brazo.
  - Usando un gripper doble que cargue el cilindro nuevo y retire la pieza terminada en una sola apertura de puerta. Eso ahorra una apertura y un cierre por ciclo (≈ 15–20 s).

---

## 10. Bitácora: dificultades y aprendizajes

| # | Problema | Causa | Solución / aprendizaje |
|---|---|---|---|
| 1 | No encontrábamos *From Layout* | RobotStudio en español | Está en **Inicio → Controlador virtual → Desde diseño…**. El controlador por defecto venía con un IRB 140 y se cambió por el IRB 1600. |
| 2 | La posición Home chocaba con el gabinete | Home por defecto | Home articular `[0,-30,30,0,60,0]`. |
| 3 | Los cilindros salían "volando" o se acumulaban | Copias antiguas en la cola, origen de la plantilla desplazado y falta del enlace `Copy → Back` | Copias *Transient*, plantilla recreada en (0,0,0) y enlace de propiedades agregado. Lección: en las bandas, la plantilla y los enlaces son tan importantes como las conexiones de señales. |
| 4 | La banda de bandejas no se movía | Faltaban los enlaces de propiedades | `Source_3.Copy → Q_entrada.Back` y `PS_llenado.SensedPart → Q_salida.Back`. |
| 5 | No se podían forzar las salidas desde el simulador de E/S | *Access Level* de las señales | Access Level **All** y reinicio en caliente. |
| 6 | El gripper no agarraba | LineSensor con coordenadas erradas (Z mal digitada), definido con `tool0` y sin conectar al gripper | Sensor redefinido con el TCP real y conectado a `Gripper`. Se verificó que `SensedPart` detectara el cilindro. |
| 7 | Error 50050 *Posición fuera del área de trabajo* | La cama estaba al límite del alcance | `wobjCNC` ajustado a X = 925 mm y aproximación a +110 mm. |
| 8 | Error 50027 *Eje fuera de rango* (J1 ≈ 178°) | Configuración del brazo "volteada" con `ConfL\Off` | `MoveAbsJ jHome` al inicio de cada etapa. |
| 9 | Advertencias 50024 de trayectoria de esquina | Zonas grandes antes de instrucciones lógicas | Zonas `fine` antes de `SetDO`/`WaitTime`. |
| 10 | La puerta "se corría" (Y = 1471 mm) | Simulación detenida a mitad del empuje, varias veces | Puerta reubicada en (0,0,0) y `bPuertaAbierta` sincronizada. Lección: detener siempre con **Detener** de la interfaz, que termina la pieza y deja la puerta cerrada. |
| 11 | La bandeja nueva no aparecía | Se arrancaba el programa desde el FlexPendant sin **Reproducir** la simulación, y el sensor conservaba el valor de una corrida anterior | Arrancar siempre con **Simulación → Reproducir**. `rInicializar` ahora pide siempre una bandeja y un cilindro nuevos. |
| 12 | ScreenMaker no conectaba al controlador | ScreenMaker solo traía SDK para RobotWare 5 | Se agregaron las opciones 616-1/617-1 al sistema sin éxito. La HMI se implementó con `UIMessageBox`/`UINumEntry` sobre las mismas variables PERS. |
| 13 | Error 40228 al arrancar | `UIMessageBox` necesita un FlexPendant conectado | Abrir el FlexPendant virtual **antes** de iniciar el programa. |

**Aprendizajes generales**

- Las bandas y sensores virtuales son la parte más delicada de la estación. Conviene probar cada componente inteligente por separado (con *Execute* y el simulador de E/S) antes de integrarlo con el robot.
- Calcular las posiciones con `Offs` a partir de pocos puntos base hizo muy fácil corregir la celda: al mover la CNC solo se cambió un objeto de trabajo.
- Las limitaciones de alcance y de configuración del brazo se deben revisar al ubicar los elementos, no después de programar.

---

## 11. Cómo abrir y simular la estación

1. Descomprime el **Pack and Go** (`Reto2_CNC.rspag`) en RobotStudio: **Archivo → Compartir → Desempaquetar y trabajar**.
2. Abre el **FlexPendant virtual**: **Controlador → FlexPendant → IRC5 FlexPendant**.
3. En el FlexPendant pulsa **PP to Main** y luego **Yes**.
4. En RobotStudio pulsa **Simulación → Reproducir**. El robot va a Home, llegan una bandeja y un cilindro, y aparece el panel.
5. En el panel pulsa **Tiempo** para ajustar el fresado (180 s por defecto) y luego **Iniciar**.
6. Para terminar pulsa **Detener** en el panel y después **Parar** en RobotStudio.

---

## 12. Estructura del repositorio

```
├── README.md                 ← este documento (bitácora)
├── RAPID/
│   └── MainModule.mod        ← código RAPID comentado
├── docs/
│   └── img/                  ← capturas de la estación, herramienta, lógica y HMI
└── station/
    └── ENLACE_PACKANDGO.md   ← enlace a Google Drive con el .rspag (si pesa más de 100 MB)
```
