# Reto 3 · Aplicación de sellante a parabrisas

- Johann Baudilio Barinas Sánchez
- Santiago Alfonso Benavides Cabrera
- Carlos Javier Rolón Espitia

Proyecto Final – Robótica Industrial · 2026-II · Universidad Nacional de Colombia

## Contenido

1. [Descripción de la solución](#1-descripción-de-la-solución)
2. [Selección del robot](#2-selección-del-robot)
3. [Alistamiento de la celda](#3-alistamiento-de-la-celda)
4. [Herramienta](#4-herramienta)
5. [Diagrama de flujo](#5-diagrama-de-flujo)
6. [Código RAPID](#6-código-rapid)
7. [Interfaz HMI](#7-interfaz-hmi)
8. [Tiempo de ciclo y comparación con el tiempo manual](#8-tiempo-de-ciclo-y-comparación-con-el-tiempo-manual)
9. [Decisiones de diseño y aprendizajes](#9-decisiones-de-diseño-y-aprendizajes)
10. [Cómo abrir y simular el proyecto](#10-cómo-abrir-y-simular-el-proyecto)
11. [Video de sustentación](#11-video-sustentacion)

---

## 1. Descripción de la solución

El robot toma un parabrisas de la banda de entrada con ventosas, lo lleva frente a una **boquilla fija** que aplica un cordón de sellante en todo el borde, y lo deja en la banda de salida. Cada **N parabrisas** (N = 5 por defecto, configurable) el robot limpia la boquilla con un cepillo montado en la pinza. La limpieza también puede pedirse manualmente.

Todo el proyecto es 100 % virtual: la celda, la herramienta, los objetos, las bandas y los sensores se modelan en RobotStudio y su comportamiento se implementa con componentes inteligentes (*Smart Components*) conectados al controlador virtual. El ciclo se controla desde una interfaz en el FlexPendant hecha con ScreenMaker.

| Elemento | Valor |
|---|---|
| Robot | ABB IRB 4600-40/2.55 |
| Controlador | IRC5, RobotWare 6.16 |
| Objeto | Parabrisas 1400 × 800 mm, espesor 3 mm, ≈ 8,5 kg |
| Herramienta de agarre | Pinza de ventosas (`tVentosa`), 15 kg |
| Herramienta de proceso | Boquilla fija (`tBoquilla`, TCP estacionario) |
| Velocidad de sellado | 100–300 mm/s (por defecto 200 mm/s), `MoveC` a velocidad constante |
| Limpieza | Cada N = 5 vidrios o a demanda, con cepillo en la pinza |

![Vista de la celda en RobotStudio](../media/preview_estacion.png)

---

## 2. Selección del robot

Se escogió el **IRB 4600-40/2.55** de la biblioteca de RobotStudio.

- **Carga útil (40 kg):** el robot carga la pinza (15 kg) más el parabrisas (≈ 8,5 kg), es decir ≈ 23,5 kg. Queda un margen cercano al 40 % para la dinámica y para el momento que genera el vidrio extendido. La masa del vidrio sale de 1,4 × 0,8 m ≈ 1,1 m² × 3 mm × 2500 kg/m³ ≈ 8,4 kg.
- **Alcance (2,55 m):** la punta de la boquilla está a ≈ 1,93 m de la base del robot y las bandas de entrada y salida quedan dentro de su radio de trabajo, lo que permite orientar el vidrio frente a la boquilla sin llegar a la extensión máxima.
- **Disponibilidad:** es un robot de manipulación de uso común, con modelo y controlador virtual en la biblioteca.

---

## 3. Alistamiento de la celda

### 3.1 Elementos modelados

| Elemento | Descripción |
|---|---|
| `parabrisas` | Casquete esférico: cara convexa R = 2500 mm, cara cóncava R = 2497 mm, 1400 × 800 mm, espesor 3 mm. |
| `pinza` | Pinza de ventosas con cepillo de limpieza integrado. |
| `boquilla` | Boquilla fija sobre un pedestal; punta en (1929,3 ; 0 ; 974,3) mm respecto a la base del robot, horizontal y apuntando hacia el robot. |
| `BandaEntrada` | Banda donde llega el parabrisas, con sensor de tope. |
| `BandaSalida` y `SoporteSalida` | Zona de salida donde el robot deja el vidrio sellado. |

### 3.2 Componentes inteligentes

| Smart Component | Función |
|---|---|
| `SC_BandaEntrada` | Crea parabrisas (`Source`), los desplaza (`Queue`, `LinearMover`), los detecta al final de la banda (`LineSensor`, `PlaneSensor`) y detiene la banda mientras el robot los toma. |
| `SC_Salida` | Recibe el vidrio, lo desplaza y lo elimina (`Sink`); informa cuando la zona de salida está libre. |
| `SC_Ventosa` | `Attacher` y `Detacher` activados por la salida digital `do_Ventosas`. |

### 3.3 Señales de E/S

Definidas en [`rapid/EIO.cfg`](../rapid/EIO.cfg):

| Señal | Tipo | Función |
|---|---|---|
| `di_VidrioInicio` | DI | Pulso cuando un vidrio entra a la banda; la interrupción `trapEntra` lo cuenta. |
| `di_VidrioListo` | DI | Vidrio detenido en el sensor de tope y listo para tomar. |
| `di_SalidaLibre` | DI | La zona de salida está libre para entregar. |
| `do_Ventosas` | DO | Activa las ventosas (Attacher) o las libera (Detacher). |
| `do_Sellante` | DO | Activa el dispensador; se muestra con *TCP Trace* mientras está activo. |
| `do_Limpieza` | DO | Indica limpieza en curso. |

### 3.4 Objetos de trabajo

| Objeto de trabajo | Uso |
|---|---|
| `wobjEntrada` | Ápice del vidrio cuando está detenido en el tope de entrada. |
| `wobjSalida` | Ápice del vidrio al soltarlo en la salida. |
| `wobjVidrio` | **Sostenido por el robot** (`robhold` y `ufprog` en TRUE). Origen en el ápice de la cara convexa. Es la referencia del sellado. |

---

## 4. Herramienta

### 4.1 Pinza de ventosas (`tVentosa`)

- TCP en `[0, 0, 200]` mm, con la pinza apuntando hacia abajo.
- Masa de 15 kg y centro de gravedad en `[0, 0, 100]`.
- Agarre y liberación con **Attacher** y **Detacher**, activados por `do_Ventosas`.
- Lleva un **cepillo** integrado para limpiar la boquilla (`tCepillo`).
<img width="422" height="355" alt="Captura de pantalla 2026-12-14 183814" src="https://github.com/user-attachments/assets/087f6dda-821a-47dc-a356-97d82718ab92" />

### 4.2 Boquilla fija (`tBoquilla`): TCP estacionario

Como la boquilla está fija y el robot mueve la pieza, se usa un **TCP estacionario**:

```rapid
PERS tooldata tBoquilla := [FALSE,[[1929.3,0,974.3],[0.5,0.5,-0.5,-0.5]],[0.001,[0,0,0.001],[1,0,0,0],0,0,0]];
PERS wobjdata wobjVidrio := [TRUE,TRUE,"",[[0,0,200],[0,1,0,0]],[[0,0,0],[1,0,0,0]]];
```

- `robhold = FALSE` en la herramienta: la boquilla no va en el robot.
- `robhold = TRUE` en el objeto de trabajo: el vidrio sí va sostenido por el robot.
- El eje Z de la herramienta es el −X del mundo (hacia el robot), el eje X es −Y y el eje Y es +Z. Así el lado largo del vidrio queda horizontal y el corto vertical.
- Con esta definición, la velocidad `v_tcp` de los `MoveC` es la del cordón respecto al vidrio.
<img width="871" height="617" alt="Captura de pantalla 2026-12-15 172242" src="https://github.com/user-attachments/assets/87b22fa5-902c-45a8-8a02-56a0b802c86c" />


---

## 5. Diagrama de flujo

```mermaid
flowchart TD
    A([Inicio]) --> B[Inicializar: señales en 0, interrupción de conteo]
    B --> C{¿bResetConteo?}
    C -- Sí --> C1[Poner contadores en 0] --> D
    C -- No --> D{¿bHome?}
    D -- Sí --> D1[IrAHome] --> E
    D -- No --> E{¿bStart?}
    E -- No --> E1[Estado DETENIDO<br/>atender limpieza manual] --> C
    E -- Sí --> F{¿di_VidrioListo?}
    F -- Sí --> G[CicloVidrio]
    F -- No --> F1{¿bLimpiarYa?}
    F1 -- Sí --> L[Limpiar]
    F1 -- No --> F2[Estado ESPERANDO VIDRIO] --> C
    G --> G1[Tomar: ventosas ON]
    G1 --> G2[CheckPausa]
    G2 --> G3[Sellar: 4 tramos MoveC con do_Sellante ON]
    G3 --> G4[CheckPausa]
    G4 --> G5[Entregar: espera di_SalidaLibre, ventosas OFF]
    G5 --> G6[Contar sellado y medir tiempo de ciclo]
    G6 --> H{¿nDesdeLimpia ≥ N<br/>o bLimpiarYa?}
    H -- Sí --> L
    H -- No --> C
    L --> L1[Cepillo sobre la boquilla, barrido en Y ×3] --> L2[nLimpiezas+1, nDesdeLimpia=0] --> C
```

| Etapa | Acción |
|---|---|
| **Inicializar** | Pone las salidas en 0, borra el estado de pausa y limpieza, y conecta la interrupción que cuenta los vidrios que entran. |
| **Tomar** | `MoveJ` a la aproximación (300 mm sobre el vidrio), `MoveL` a 40 mm, `MoveL` a `v50` hasta tocar el vidrio, ventosas ON, `GripLoad ldVidrio` y retirada a 300 mm. |
| **Sellar** | Gira el vidrio en el aire hasta dejarlo de pie con la cara cóncava hacia la boquilla. Se coloca en el punto de inicio, activa `do_Sellante` y recorre los **cuatro lados** con `MoveC` a velocidad constante. Apaga el sellante y se aleja. |
| **Entregar** | Espera `di_SalidaLibre`, devuelve el vidrio a horizontal, baja con velocidades decrecientes, ventosas OFF y retira. |
| **Limpiar** | Va a Home, activa `do_Limpieza`, aproxima el cepillo a la punta de la boquilla y barre 3 veces en Y con `MoveL` a `v100`. |
| **CheckPausa** | Atiende la pausa **entre etapas**, nunca a mitad del cordón de sellante. |

---

## 6. Código RAPID

Módulos en [`rapid/`](../rapid/): `CalibData.mod` (herramienta `tVentosa`) y [`Sellado.mod`](../rapid/Sellado.mod) (lógica completa del reto).

### 6.1 Geometría del vidrio

```rapid
CONST num cRext  := 2500;  ! radio cara convexa
CONST num cRint  := 2497;  ! radio cara cóncava (donde va el cordón)
CONST num cZc    := -2500; ! centro de la esfera en el marco del vidrio
CONST num cSemiX := 700;   ! medio largo
CONST num cSemiY := 400;   ! medio ancho
CONST num cInset := 12;    ! borde → centro del cordón
CONST num cStand := 4;     ! separación boquilla–vidrio
```
<img width="1067" height="475" alt="Captura de pantalla 2026-12-15 172304" src="https://github.com/user-attachments/assets/145f6496-3adf-48f6-af64-f325c420cdbd" />


### 6.2 Cálculo de los puntos del cordón (`TargetBorde`)

Los puntos **no se enseñan uno por uno**: se calculan con la geometría de la esfera. Dado un punto `(x, y)` del marco del vidrio:

1. `zz = √(Rint² − x² − y²)` es la altura sobre la cara cóncava.
2. La normal es `n = (x, y, zz) / Rint`.
3. El punto se desplaza `cStand` (4 mm) a lo largo de la normal, por el lado cóncavo.
4. La orientación se obtiene alineando el eje Z de la herramienta con la normal `n` (rotación mínima respecto al marco del vidrio), expresada como cuaternión.

Se usan **8 puntos** (4 esquinas y 4 puntos medios). Cada lado del vidrio es un arco de circunferencia (plano `x = cte` o `y = cte` cortando la esfera), por lo que **3 puntos definen el arco exacto** y se recorre con `MoveC`.

### 6.3 Rutina de sellado

```rapid
MoveJ Offs(pC1,0,0,-cAlzado), v500, z20, tBoquilla \WObj:=wobjVidrio;
MoveL pC1, v100, fine, tBoquilla \WObj:=wobjVidrio;
SetDO do_Sellante, 1;
MoveC pM1, pC2, vSello, z1,   tBoquilla \WObj:=wobjVidrio;   ! lado 1
MoveC pM2, pC3, vSello, z1,   tBoquilla \WObj:=wobjVidrio;   ! lado 2
MoveC pM3, pC4, vSello, z1,   tBoquilla \WObj:=wobjVidrio;   ! lado 3
MoveC pM4, pC1, vSello, fine, tBoquilla \WObj:=wobjVidrio;   ! lado 4
SetDO do_Sellante, 0;
```

- Los tramos de proceso son `MoveC` a **velocidad constante** (`vSello.v_tcp = nVelSello`).
- La velocidad se limita a 100–300 mm/s antes de aplicarla.
- La aproximación se hace con `MoveJ` y el punto inicial con `fine`; entre lados se usa `z1` para no frenar en las esquinas.

### 6.4 Variables `PERS` compartidas con la HMI

| Variable | Tipo | Función |
|---|---|---|
| `bStart`, `bPause`, `bHome` | bool | Control del ciclo |
| `bLimpiarYa` | bool | Solicitud de limpieza |
| `bResetConteo` | bool | Reinicia contadores |
| `bEnHome` | bool | Robot en Home |
| `nLimpiarCada`, `nVelSello` | num | Parámetros configurables |
| `nEntrados`, `nSellados`, `nLimpiezas`, `nDesdeLimpia`, `nTramo`, `nTiempoCiclo` | num | Contadores y estado |
| `sEstado` | string | Estado de texto para la HMI |

### 6.5 Decisiones de código

- **Interrupción para contar** los vidrios que entran (`ISignalDI` y `trapEntra`), independiente del ciclo.
- **Pausa entre etapas** para no interrumpir el cordón de sellante.
- **Tiempo de ciclo** medido con un reloj (`ckCiclo`) desde que se detecta el vidrio hasta que se entrega.
- **Velocidades** coherentes con la carga: aproximación y toma a `v50`–`v200`, movimientos con carga a `v500`, sellado a 100–300 mm/s.

---

## 7. Interfaz HMI

Proyecto de ScreenMaker en [`hmi/HMI_reto3/`](../hmi/HMI_reto3/). Una sola pantalla (`MainScreen`) para el FlexPendant, con cuatro grupos: *Proceso de sellado*, *Limpieza de boquilla*, *Control del ciclo* y *Señales y contadores*.

| Grupo | Control | Enlace |
|---|---|---|
| **Control del ciclo** | Iniciar | escribe `bStart` |
| | Pausa | escribe `bPause` |
| | Ir a Home | escribe `bHome` |
| | Reiniciar conteo | `bResetConteo` |
| **Señales y contadores** | LED Vidrio detectado | `di_VidrioListo` |
| | LED Ventosas activas | `do_Ventosas` |
| | LED Salida libre | `di_SalidaLibre` |
| | LED Robot en Home | `bEnHome` |
| | Sellados, Limpiezas, Ciclo [s], Estado | `nSellados`, `nLimpiezas`, `nTiempoCiclo`, `sEstado` |

---

## 8. Tiempo de ciclo y comparación con el tiempo manual

### 8.1 Tiempo de ciclo en la simulación

Tiempo medido con `ckCiclo` (desde la detección del vidrio hasta terminar la entrega, **sin incluir la limpieza**), con `nVelSello` = 200 mm/s. En la corrida guardada en el controlador el robot completó 49 sellados y 9 limpiezas.

| | Valor |
|---|---|
| Tiempo por parabrisas | **53,4 s** |
| Limpieza (estimada ≈ 10 s cada 5 vidrios) | ≈ 2 s por vidrio |
| **Tiempo efectivo por vidrio** | **≈ 55,4 s** |
| Producción | ≈ 65 vidrios/hora |

**Tiempo de sellado calculado.** El cordón (a 12 mm del borde, sobre la esfera de R = 2497 mm) mide:

- Lados largos: 2 × ≈ 1394 mm
- Lados cortos: 2 × ≈ 779 mm
- **Perímetro ≈ 4,35 m**

| Velocidad de sellado | Tiempo del cordón |
|---|---|
| 100 mm/s | 43,5 s |
| 200 mm/s | 21,7 s |
| 300 mm/s | 14,5 s |

**Desglose estimado a 200 mm/s**

| Etapa | Tiempo |
|---|---|
| Sellado (cálculo) | ≈ 21,7 s |
| Esperas fijas del código (`WaitTime` 1 + 0,3 + 0,3) | 1,6 s |
| Home, toma, giro del vidrio y entrega (resto, por diferencia) | ≈ 30 s |
| **Total medido** | **53,4 s** |

### 8.2 Estimación del tiempo manual

Estimación con criterio propio, para un operario con pistola manual de sellante y ayuda de ventosa manual:

| Tarea | Tiempo |
|---|---|
| Tomar el vidrio de la banda | 8 s |
| Llevarlo a la estación y orientarlo | 7 s |
| Aplicar el cordón de 4,35 m a ≈ 70 mm/s | ≈ 62 s |
| Dejarlo en la salida | 8 s |
| Limpiar la boquilla (≈ 20 s cada 5 vidrios) | 4 s |
| **Total** | **≈ 90 s por vidrio** (≈ 40 vidrios/hora) |

### 8.3 Comparación

| | Robot (simulación) | Manual (estimado) |
|---|---|---|
| Tiempo por vidrio | 55,4 s | ≈ 90 s |
| Vidrios por hora | ≈ 65 | ≈ 40 |
| **Reducción del tiempo** | **≈ 38 %** | — |
| Calidad del cordón | Velocidad y distancia constantes | Depende del operario |
| Riesgo para el operario | Sin carga ni contacto con el sellante | Carga repetitiva y químicos |

### 8.4 Oportunidades para reducir el ciclo

- Subir `nVelSello` a 300 mm/s ahorra ≈ 7 s.
- Eliminar el `MoveAbsJ jHome` al inicio de cada `CicloVidrio`.
- Eliminar el `WaitTime 1` en `Tomar`.

Con esto el ciclo podría acercarse a **40–45 s** (estimación).

---

## 9. Decisiones de diseño y aprendizajes

- **TCP estacionario:** la boquilla fija obliga a distinguir `robhold` de la herramienta (FALSE) y del objeto de trabajo (TRUE). Con esto la velocidad programada es la del cordón sobre el vidrio.
- **Puntos del cordón calculados:** en lugar de enseñar puntos sobre una superficie curva, se calculan con la ecuación de la esfera y se orienta la boquilla normal a la superficie. Así cambiar el tamaño del vidrio o el margen al borde solo requiere cambiar constantes.
- **Arcos exactos:** como cada lado es la intersección de un plano con la esfera, tres puntos por lado definen el arco con `MoveC`.
- **Giro del vidrio:** el vidrio llega horizontal y se sella de pie. El giro se hace en los `MoveJ` de aproximación, lo que exige cuidar singularidades y colisiones con la boquilla y el pedestal.
- **Pausa segura:** la pausa solo se atiende entre etapas para no dejar el cordón de sellante interrumpido.
- **Coordinación con Smart Components:** banda, sensor y robot se sincronizan solo con señales digitales, como en una celda real.

---

## 10. Cómo abrir y simular el proyecto

1. Abrir el Pack and Go (`.rspag`) de la carpeta [`station/`](../station/) en RobotStudio (*Archivo → Abrir*) y seguir el asistente de desempaquetado.
2. Iniciar el controlador virtual `IRB4600_40_255`.
3. Abrir **ScreenMaker** (pestaña *Add-Ins*), cargar [`hmi/HMI_reto3/HMI_reto3.smk`](../hmi/HMI_reto3/HMI_reto3.smk) y ejecutarlo en el FlexPendant virtual.
4. Iniciar la simulación y usar **Iniciar** en la HMI.

Requisitos: RobotStudio con RobotWare 6.16 y el complemento ScreenMaker.

---

## 11. video sustentacion

https://drive.google.com/file/d/1AC5WsrlGd4Ll7tueO6QtUDRJ-OEszpYY/view?usp=sharing
