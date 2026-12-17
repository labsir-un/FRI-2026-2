# Reto 4: Automatización de Empaque de Cubiertos Plásticos (ABB IRB 1200)

**Universidad Nacional de Colombia**  
**Asignatura:** Robótica Industrial — Semestre 2026-II  
**Laboratorio:** LabSIR  
**Integrantes:**
- David Alejandro Botero
- Juan Camilo Castillo
- David Santiago Pérez

**Docentes:** Ricardo Emiro Ramirez Heredia - Pedro Fabian Cardenas  

**Carpeta completa proyecto:**  (https://drive.google.com/drive/folders/1xbY1QKz02wUqVvZpmi2scH0s6CysqSSp?usp=drive_link)

**Estación RobotStudio (Pack and Go `.rspag`):**: https://drive.google.com/file/d/1ikBmOCjuTE5jUcaPc7axqBLtH7mFgz_c/view?usp=drive_link

**Video de Presentación :** https://drive.google.com/file/d/1GQ9CgoptiU5eSHRjQnqpIlUIfMiDtQnh/view?usp=sharing

---

## 1. Descripción de la Solución y Alistamiento de la Celda

<img width="1527" height="664" alt="image" src="https://github.com/user-attachments/assets/acf1bf4d-d59f-4d80-ba38-466cf1cd400e" />


En este proyecto se desarrolló y validó en **ABB RobotStudio** una celda industrial virtual 100 % automatizada para el **Reto 4: Empaque de Cubiertos Plásticos**, donde un manipulador **ABB IRB 1200-5/0.9** (`IRB1200_5_90`, controlador **RobotWare 6.16**) recoge tenedores y cucharas plásticos desde dos bandas transportadoras independientes, los reorienta durante el traslado y los deposita ordenadamente en una caja de **10 compartimentos (5 tenedores `T1–T5` y 5 cucharas `C1–C5`)** que llega y se despacha sobre una tercera banda.

### 1.1 Justificación del Robot Seleccionado
- **Modelo:** ABB `IRB1200_5_90`
- **Carga útil:** 5 kg (amplio margen para la herramienta de succión y cubiertos plásticos livianos).
- **Alcance:** 0.9 m (suficiente para cubrir las dos bandas de alimentación de cubiertos y la banda de cajas en una celda compacta y ágil).
- **Ventaja:** Permite altas velocidades de desplazamiento en vacío y con carga liviana, cumpliendo los lineamientos del reto sin singularidades ni colisiones.

### 1.2 Elementos Modelados en la Celda
- **Banda de Tenedores (`SC_BandaTenedores`):** Alimenta tenedores plásticos (`tenedor_base`), los desplaza con `SurfaceVelocity = 500 mm/s` y se detiene al detectar pieza en el `LineSensor`.
- **Banda de Cucharas (`SC_BandaCucharas`):** Alimenta cucharas plásticas (`cuchara_base`), las desplaza con `SurfaceVelocity = 500 mm/s` y se detiene al detectar pieza en el `LineSensor_2`.
- **Banda de Cajas (`SC_BandaCajas`):** Transporta la caja de 10 compartimentos (`caja cubiertos`) con `SurfaceVelocity = 300 mm/s`, la detiene en la posición de llenado (`LineSensor_3`) y, al recibir la orden de despacho (`DO_DespacharCaja`) o detectar la caja llena en el `VolumeSensor`, la elimina con `Sink` y genera una nueva caja vacía con `Source_3`.
- **Herramienta de Succión (`SC_Ventosa`):** Efector final tipo ventosa montado en la brida del robot con su respectivo `Tool_Ventosa` y lógica de agarre/liberación mediante `Attacher_2` y `Detacher`.
- **Objetos de Trabajo (`wobj`):** Configurados para referenciar las posiciones de toma y entrega de forma parametrizada mediante desplazamientos (`Offs`) a partir de puntos base.

### 1.3 Bitácora de Desarrollo (Dificultades y Soluciones)
1. **Doble generación de piezas al iniciar la simulación:** Al arrancar la estación, `En_Banda` activaba el bloque `Source` mientras el `LineSensor` aún estaba en `0`, generando un doble pulso y haciendo que dos piezas aparecieran superpuestas y salieran volando. **Solución:** Se ajustó el parámetro **`Delay`** de la compuerta lógica `LogicGate [AND]` (`8.0 s` en las bandas de cubiertos y `1.0 s` en la banda de cajas) para filtrar el flanco inicial y espaciar la generación.
2. **Caída de la caja al activar `PARO`:** Cuando se ejecutaba `Reset DO_BandaCajas` durante el estado `PARO`, se desactivaba el control físico y la caja junto con los cubiertos atravesaba la banda. **Solución:** En `ChequearHMI()` se mantuvo habilitado el cuerpo físico (`Enabled = 1`) de la banda, deteniendo únicamente el movimiento superficial (`SurfaceVelocityEnabled = 0`) y apagando la ventosa (`Reset DO_Ventosa`).
3. **Control desde HMI en tiempo real:** Los botones iniciales de ScreenMaker se reemplazaron por controles tipo **Switch** enlazados directamente a variables booleanas persistentes en RAPID (`HMI_Iniciar`, `HMI_Pausar`, `HMI_Paro`, `HMI_ResetConteo`) para poder detener, pausar y reanudar de forma segura.
4. **Sincronización segura de inicio y error de sintaxis:** Se agregó `WaitUntil HMI_Iniciar = TRUE;` (cuidando el punto y coma `;` final) en `Module1` para garantizar que el robot permanezca en *Home* esperando la orden de arranque desde el FlexPendant virtual.
5. **Reinicio de conteo instantáneo:** En `ChequearHMI()`, al activar `HMI_ResetConteo`, el código pone `ContadorCajas := 0;` y vuelve automáticamente la variable a `FALSE` en milisegundos, haciendo que el switch se reinicie visualmente solo.

---

## 2. Arquitectura y Diagramas de Flujo (ISO 5807)

Todos los diagramas fueron elaborados en formato vectorial SVG siguiendo la normativa estándar **ISO 5807** (óvalos para Inicio/Fin, rectángulos para Procesos, rombos para Decisiones, paralelogramos para Entrada/Salida y rectángulos con doble línea lateral para Subrutinas).

### 2.1 Lógica General de la Estación (Señales E/S)
Flujo completo de señales digitales entre el FlexPendant virtual (ScreenMaker), el controlador `IRB1200_5_90` y los cuatro *SmartComponents*.

![Lógica de Estación ISO 5807](./Logica_Estacion_ISO5807.svg)

### 2.2 SmartComponent: `SC_BandaTenedores`
Controla el avance, detección (`LineSensor`) y generación temporizada (`Delay 8.0 s`) de tenedores.

![SC_BandaTenedores ISO 5807](./SC_BandaTenedores_ISO5807.svg)

### 2.3 SmartComponent: `SC_BandaCucharas`
Controla el avance, detección (`LineSensor_2`) y generación temporizada (`Delay 8.0 s`) de cucharas.

![SC_BandaCucharas ISO 5807](./SC_BandaCucharas_ISO5807.svg)

### 2.4 SmartComponent: `SC_BandaCajas`
Gestiona la llegada de la caja vacía, su parada en la zona de llenado (`LineSensor_3`), el despacho mediante `VolumeSensor` + `Sink` y la generación de una nueva caja (`LogicGate_10 [OR]` → `Source_3`).

![SC_BandaCajas ISO 5807](./SC_BandaCajas_ISO5807.svg)

### 2.5 SmartComponent: `SC_Ventosa`
Controla la succión de la herramienta (`DO_Ventosa`), la actualización periódica del sensor de proximidad (`Timer` cada `0.1 s`), el `Positioner` en el TCP y las acciones de `Attacher_2` / `Detacher` (`KeepPosition = True`).

![SC_Ventosa ISO 5807](./SC_Ventosa_ISO5807.svg)

### 2.6 Diagrama de Flujo del Código RAPID (`Module1`)
Describe el ciclo principal `PROC main()` y la subrutina de monitoreo y seguridad `PROC ChequearHMI()`.

![Código RAPID ISO 5807](./Codigo_RAPID_ISO5807.svg)

---

## 3. Herramienta Diseñada (`SC_Ventosa` y TCP)

- **Tipo:** Ventosa de vacío simple para manipulación de cubiertos plásticos livianos.
- **TCP (`Tool_Ventosa`):** Ubicado en el extremo inferior de la copa de succión, alineado con el eje Z de la herramienta para garantizar aproximaciones verticales limpias tanto en la banda como en los compartimentos de la caja.
- **Funcionamiento en simulación:**
  - Cuando `DO_Ventosa = 1`, se activa `LineSensor_2` (rango de `5 mm`, radio `20 mm`) y se actualiza su posición respecto al TCP con `Positioner`.
  - Un bloque `Timer` configurado con **`Interval = 0.1 s`** (`Repeat = True`) evalúa continuamente la detección del cubierto y dispara `Attacher_2` (`Mount = False`).
  - Cuando `DO_Ventosa = 0`, `LogicGate [NOT]` apaga el sensor y activa `Detacher` (`KeepPosition = True`), liberando el cubierto exactamente dentro de su compartimento.

<img width="876" height="465" alt="image" src="https://github.com/user-attachments/assets/3bdb0f95-7e1a-4c2a-8eab-66d60ead192f" />
<img width="455" height="487" alt="image" src="https://github.com/user-attachments/assets/7775dfaf-2862-4c35-a07b-e923d47faaf7" />


---

## 4. Código Fuente RAPID (`Module1`)

El controlador ejecuta `T_ROB1/Module1`, estructurado en dos rutinas principales:
1. **`PROC main()`:** Inicializa salidas (`Reset`/`Set` de bandas y `Reset DO_Ventosa`), desplaza el robot a `Home` (`Target_60`), espera `HMI_Iniciar = TRUE;` y entra en el ciclo continuo de empaque (`WHILE TRUE DO`) llenando los 5 tenedores (`T1–T5`) y las 5 cucharas (`C1–C5`) mediante posiciones calculadas con `Offs`. Al completar los 10 cubiertos, incrementa `ContadorCajas` y envía el pulso `DO_DespacharCaja`.
2. **`PROC ChequearHMI()`:** Se invoca antes de cada espera de sensor y atiende de forma prioritaria las señales del FlexPendant:
   - **`HMI_ResetConteo`:** Reinicia `ContadorCajas := 0` y apaga el flag automáticamente.
   - **`HMI_Paro`:** Cambia `HMI_Estado := "PARO"`, apaga la ventosa (`Reset DO_Ventosa`) y mantiene el robot detenido en un `WHILE` hasta que se desactive el switch.
   - **`HMI_Pausar`:** Cambia `HMI_Estado := "PAUSA"` y suspende el ciclo con `WaitTime 0.1;` sin soltar la pieza ni alterar la física de las bandas.

> ## 4. Código Fuente RAPID (`Module1`)

El controlador ejecuta `T_ROB1/Module1`, estructurado en dos rutinas principales:
1. **`PROC main()`:** Inicializa salidas (`Reset`/`Set` de bandas y `Reset DO_Ventosa`), desplaza el robot a `Home` (`Target_60`), espera `HMI_Iniciar = TRUE;` y entra en el ciclo continuo de empaque (`WHILE TRUE DO`) llenando los 5 tenedores (`T1–T5`) y las 5 cucharas (`C1–C5`) mediante posiciones calculadas con `Offs`. Al completar los 10 cubiertos, incrementa `ContadorCajas` y envía el pulso `DO_DespacharCaja`.
2. **`PROC ChequearHMI()`:** Se invoca antes de cada espera de sensor y atiende de forma prioritaria las señales del FlexPendant:
   - **`HMI_ResetConteo`:** Reinicia `ContadorCajas := 0` y apaga el flag automáticamente.
   - **`HMI_Paro`:** Cambia `HMI_Estado := "PARO"`, apaga la ventosa (`Reset DO_Ventosa`) y mantiene el robot detenido en un `WHILE` hasta que se desactive el switch.
   - **`HMI_Pausar`:** Cambia `HMI_Estado := "PAUSA"` y suspende el ciclo con `WaitTime 0.1;` sin soltar la pieza ni alterar la física de las bandas.

<details>
<summary><b>📄 Haz clic aquí para ver el código completo de Module1.mod</b></summary>

```rapid
MODULE Module1
    CONST robtarget Target_20:=[[15,0,4.9996],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_30:=[[10,0,0],[0,0,1,0],[-2,0,-2,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_10:=[[0,0,-0.0004],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_40:=[[-312.5,15.4,3.0916],[0,-0.707106781,0.707106781,0],[-1,-1,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_50:=[[-127.5,15.4,3.0916],[0,-0.707106781,0.707106781,0],[-1,-1,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_60:=[[508.616623489,0,821.2926],[0.5,0,0.866025404,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_80:=[[15,0,79.9996],[0,0,1,0],[1,0,1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_90:=[[10,0,180],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_110:=[[-127.5,15.4,73.0916],[0,-0.707106781,0.707106781,0],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_100:=[[690,-706,101.2926],[0,0,1,0],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_120:=[[-312.5,15.4,73.0926],[0,-0.707106781,0.707106781,0],[-1,0,-1,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST num PasoX := 0;
    CONST num PasoY := 75;
    ! --- Variables de los 10 LEDs (T1-T5 y C1-C5) ---
    PERS bool T1_Lleno := TRUE;
    PERS bool T2_Lleno := TRUE;
    PERS bool T3_Lleno := TRUE;
    PERS bool T4_Lleno := TRUE;
    PERS bool T5_Lleno := TRUE;

    PERS bool C1_Lleno := FALSE;
    PERS bool C2_Lleno := FALSE;
    PERS bool C3_Lleno := FALSE;
    PERS bool C4_Lleno := FALSE;
    PERS bool C5_Lleno := FALSE;

    ! --- Variables de contadores y estado para el HMI ---
    PERS num CountTenedores := 5;
    PERS num CountCucharas := 0;
    PERS num ContadorCajas := 2;
    PERS string HMI_Siguiente := "C1";
    
    PERS num HMI_TiempoCiclo := 84.788;
    PERS string HMI_Estado := "RUN";
    VAR clock RelojCiclo;
    
    ! --- Variables de control de botones (HMI) ---
    PERS bool HMI_Iniciar := TRUE;
    PERS bool HMI_Pausar := FALSE;
    PERS bool HMI_Paro := FALSE;
    PERS bool HMI_ResetConteo := FALSE;
    !***********************************************************
    !
    ! Módulo:  Module1
    !
    ! Descripción:
    !   Rutina de paletizado/empaque de 5 tenedores y 5 cucharas
    !   dentro de una caja utilizando un robot IRB1200 con ventosa
    !   (Tool_Ventosa) y bandas transportadoras sensorizadas.
    !
    ! Autor: david
    !
    ! Versión: 1.0
    !
    !***********************************************************
    
    
    !***********************************************************
    !
    ! Procedimiento Main
    !
    !   Punto de entrada principal del programa. Inicializa las
    !   bandas, coloca secuencialmente los 5 tenedores y las
    !   5 cucharas en la caja y despacha la caja llena.
    !
    !***********************************************************

    PROC main()
        ! 1. Apagar salidas inicialmente para asegurar flanco de subida (0 -> 1) al arrancar
        Reset DO_Ventosa;
        Reset DO_DespacharCaja;
        Reset DO_BandaTenedores;
        Reset DO_BandaCucharas;
        Reset DO_BandaCajas;
        WaitTime 0.3;

        ! 2. Encender bandas transportadoras para generar y avanzar las piezas
        Set DO_BandaTenedores;
        Set DO_BandaCucharas;
        Set DO_BandaCajas;

        ! 3. Ir primero a la posición de Home (Target_60)
        MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        WHILE TRUE DO
        
        
        ! Reiniciar LEDs de la caja actual y contadores parciales
        WaitUntil HMI_Iniciar = TRUE;
        T1_Lleno := FALSE;
        T2_Lleno := FALSE;
        T3_Lleno := FALSE;
        T4_Lleno := FALSE;
        T5_Lleno := FALSE;
        C1_Lleno := FALSE;
        C2_Lleno := FALSE;
        C3_Lleno := FALSE;
        C4_Lleno := FALSE;
        C5_Lleno := FALSE;
        CountTenedores := 0;
        CountCucharas := 0;
        
        HMI_Estado := "RUN";
        ClkReset RelojCiclo;
        ClkStart RelojCiclo;

        ! ===========================================================
        ! BLOQUE 1: COLOCACIÓN DE LOS 5 TENEDORES
        ! ===========================================================

        ! --- TENEDOR 1 (Desplazamiento Y = 0 mm) ---
        ! Esperar a que llegue la caja y el tenedor 1 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorTenedor, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima del tenedor (Target_80)
        MoveJ Target_80, v1000, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Descenso lento hasta el tenedor (Target_20) y activar succión
        MoveL Target_20, v150, fine, Tool_Ventosa\WObj:=wobj_Tenedor;
        Set DO_Ventosa;
        WaitTime 0.3;

        ! Subida lenta de vuelta encima del tenedor (Target_80)
        MoveL Target_80, v150, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Traslado encima del compartimento 1 en la caja (Target_120)
        MoveL Target_120, v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_40) y soltar tenedor 1
        MoveL Target_40, v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        T1_Lleno := TRUE;
        CountTenedores := 1;
        HMI_Siguiente := "T2";
        
        ! Subida lenta de vuelta encima de la caja (Target_120) para no chocar bordes
        MoveL Target_120, v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
                
        ! --- TENEDOR 2 (Desplazamiento Y = 75 mm) ---
        ! Esperar a que llegue la caja y el tenedor 2 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorTenedor, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima del tenedor (Target_80)
        MoveJ Target_80, v1000, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Descenso lento hasta el tenedor (Target_20) y activar succión
        MoveL Target_20, v150, fine, Tool_Ventosa\WObj:=wobj_Tenedor;
        Set DO_Ventosa;
        WaitTime 0.3;

        ! Subida lenta de vuelta encima del tenedor (Target_80)
        MoveL Target_80, v150, z20, Tool_Ventosa\WObj:=wobj_Tenedor;
        
        ! Traslado encima del compartimento 2 en la caja (Target_120 + 75 mm en Y)
        MoveL Offs(Target_120, 0, 75, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_40 + 75 mm en Y) y soltar tenedor 2
        MoveL Offs(Target_40, 0, 75, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        T2_Lleno := TRUE;
        CountTenedores := 2;
        HMI_Siguiente := "T3";      
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_120, 0, 75, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- TENEDOR 3 (Desplazamiento Y = 150 mm) ---
        ! Esperar a que llegue la caja y el tenedor 3 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorTenedor, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima del tenedor (Target_80)
        MoveJ Target_80, v1000, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Descenso lento hasta el tenedor (Target_20) y activar succión
        MoveL Target_20, v150, fine, Tool_Ventosa\WObj:=wobj_Tenedor;
        Set DO_Ventosa;
        WaitTime 0.3;

        ! Subida lenta de vuelta encima del tenedor (Target_80)
        MoveL Target_80, v150, z20, Tool_Ventosa\WObj:=wobj_Tenedor;
        
        ! Traslado encima del compartimento 3 en la caja (Target_120 + 150 mm en Y)
        MoveL Offs(Target_120, 0, 150, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_40 + 150 mm en Y) y soltar tenedor 3
        MoveL Offs(Target_40, 0, 150, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        T3_Lleno := TRUE;
        CountTenedores := 3;
        HMI_Siguiente := "T4";      
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_120, 0, 150, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- TENEDOR 4 (Desplazamiento Y = 225 mm) ---
        ! Esperar a que llegue la caja y el tenedor 4 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorTenedor, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima del tenedor (Target_80)
        MoveJ Target_80, v1000, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Descenso lento hasta el tenedor (Target_20) y activar succión
        MoveL Target_20, v150, fine, Tool_Ventosa\WObj:=wobj_Tenedor;
        Set DO_Ventosa;
        WaitTime 0.3;

        ! Subida lenta de vuelta encima del tenedor (Target_80)
        MoveL Target_80, v150, z20, Tool_Ventosa\WObj:=wobj_Tenedor;
        
        ! Traslado encima del compartimento 4 en la caja (Target_120 + 225 mm en Y)
        MoveL Offs(Target_120, 0, 225, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_40 + 225 mm en Y) y soltar tenedor 4
        MoveL Offs(Target_40, 0, 225, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        T4_Lleno := TRUE;
        CountTenedores := 4;
        HMI_Siguiente := "T5";      
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_120, 0, 225, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- TENEDOR 5 (Desplazamiento Y = 300 mm) ---
        ! Esperar a que llegue la caja y el tenedor 5 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorTenedor, 1;
        WaitTime 0.5;

        ! Aproximación rápida encima del tenedor (Target_80)
        MoveJ Target_80, v1000, z20, Tool_Ventosa\WObj:=wobj_Tenedor;

        ! Descenso lento hasta el tenedor (Target_20) y activar succión
        MoveL Target_20, v150, fine, Tool_Ventosa\WObj:=wobj_Tenedor;
        Set DO_Ventosa;
        WaitTime 0.3;

        ! Subida lenta de vuelta encima del tenedor (Target_80)
        MoveL Target_80, v150, z20, Tool_Ventosa\WObj:=wobj_Tenedor;
        
        ! Traslado encima del compartimento 5 en la caja (Target_120 + 300 mm en Y)
        MoveL Offs(Target_120, 0, 300, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_40 + 300 mm en Y) y soltar tenedor 5
        MoveL Offs(Target_40, 0, 300, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        T5_Lleno := TRUE;
        CountTenedores := 5;
        HMI_Siguiente := "C1";
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_120, 0, 300, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;

        ! ===========================================================
        ! BLOQUE 2: COLOCACIÓN DE LAS 5 CUCHARAS
        ! ===========================================================
        
        ! --- CUCHARA 1 (Desplazamiento Y = 0 mm) ---
        ! Esperar a que llegue la caja y la cuchara 1 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorCuchara, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima de la cuchara (Target_90)
        MoveJ Target_90, v1000, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Descenso hasta la cuchara (Target_30) y activar succión
        MoveJ Target_30, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        Set DO_Ventosa;
        WaitTime 0.9;

        ! Subida lenta de vuelta encima de la cuchara (Target_90)
        MoveL Target_90, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Traslado encima del compartimento 1 de cucharas en la caja (Target_110)
        MoveL Target_110, v300, z20, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_50) y soltar cuchara 1
        MoveL Target_50, v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        C1_Lleno := TRUE;
        CountCucharas := 1;
        HMI_Siguiente := "C2";      
        
        ! Subida lenta de vuelta encima de la caja (Target_110) para no chocar bordes
        MoveL Target_110, v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- CUCHARA 2 (Desplazamiento Y = 75 mm) ---
        ! Esperar a que llegue la caja y la cuchara 2 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorCuchara, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima de la cuchara (Target_90)
        MoveJ Target_90, v1000, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Descenso lento hasta la cuchara (Target_30) y activar succión
        MoveL Target_30, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        Set DO_Ventosa;
        WaitTime 0.9;

        ! Subida lenta de vuelta encima de la cuchara (Target_90)
        MoveL Target_90, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        
        ! Traslado encima del compartimento 2 de cucharas en la caja (Target_110 + 75 mm en Y)
        MoveL Offs(Target_110, 0, 75, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_50 + 75 mm en Y) y soltar cuchara 2
        MoveL Offs(Target_50, 0, 75, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        C2_Lleno := TRUE;
        CountCucharas := 2;
        HMI_Siguiente := "C3";        
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_110, 0, 75, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- CUCHARA 3 (Desplazamiento Y = 150 mm) ---
        ! Esperar a que llegue la caja y la cuchara 3 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorCuchara, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima de la cuchara (Target_90)
        MoveJ Target_90, v1000, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Descenso lento hasta la cuchara (Target_30) y activar succión
        MoveL Target_30, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        Set DO_Ventosa;
        WaitTime 0.9;

        ! Subida lenta de vuelta encima de la cuchara (Target_90)
        MoveL Target_90, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        
        ! Traslado encima del compartimento 3 de cucharas en la caja (Target_110 + 150 mm en Y)
        MoveL Offs(Target_110, 0, 150, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_50 + 150 mm en Y) y soltar cuchara 3
        MoveL Offs(Target_50, 0, 150, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        C3_Lleno := TRUE;
        CountCucharas := 3;
        HMI_Siguiente := "C4";        
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_110, 0, 150, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- CUCHARA 4 (Desplazamiento Y = 225 mm) ---
        ! Esperar a que llegue la caja y la cuchara 4 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorCuchara, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima de la cuchara (Target_90)
        MoveJ Target_90, v1000, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Descenso lento hasta la cuchara (Target_30) y activar succión
        MoveL Target_30, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        Set DO_Ventosa;
        WaitTime 0.9;

        ! Subida lenta de vuelta encima de la cuchara (Target_90)
        MoveL Target_90, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        
        ! Traslado encima del compartimento 4 de cucharas en la caja (Target_110 + 225 mm en Y)
        MoveL Offs(Target_110, 0, 225, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_50 + 225 mm en Y) y soltar cuchara 4
        MoveL Offs(Target_50, 0, 225, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        C4_Lleno := TRUE;
        CountCucharas := 4;
        HMI_Siguiente := "C5";        
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_110, 0, 225, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        !MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ! --- CUCHARA 5 (Desplazamiento Y = 300 mm) ---
        ! Esperar a que llegue la caja y la cuchara 5 a sus sensores
        ChequearHMI;
        WaitDI DI_SensorCaja, 1;
        WaitDI DI_SensorCuchara, 1;
        WaitTime 0.3;

        ! Aproximación rápida encima de la cuchara (Target_90)
        MoveJ Target_90, v1000, z20, Tool_Ventosa\WObj:=wobj_Cuchara;

        ! Descenso lento hasta la cuchara (Target_30) y activar succión
        MoveL Target_30, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        Set DO_Ventosa;
        WaitTime 0.9;

        ! Subida lenta de vuelta encima de la cuchara (Target_90)
        MoveL Target_90, v150, z20, Tool_Ventosa\WObj:=wobj_Cuchara;
        
        ! Traslado encima del compartimento 5 de cucharas en la caja (Target_110 + 300 mm en Y)
        MoveL Offs(Target_110, 0, 300, 0), v300, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! Descenso lento dentro de la caja (Target_50 + 300 mm en Y) y soltar cuchara 5
        MoveL Offs(Target_50, 0, 300, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;
        WaitTime 0.3;
        Reset DO_Ventosa;
        C5_Lleno := TRUE;
        CountCucharas := 5;
        HMI_Siguiente := "T1";        
        
        ! Subida lenta de vuelta encima de la caja para no chocar bordes
        MoveL Offs(Target_110, 0, 300, 0), v150, fine, Tool_Ventosa\WObj:=wobj_Caja;

        ! ===========================================================
        ! BLOQUE 3: RETORNO A HOME Y DESPACHO DE LA CAJA LLENA
        ! ===========================================================

        ! Regresar a Home (Target_60)
        MoveJ Target_60, v1000, fine, Tool_Ventosa\WObj:=wobj0;
        
        ContadorCajas := ContadorCajas + 1;
        
        ClkStop RelojCiclo;
        HMI_TiempoCiclo := ClkRead(RelojCiclo);
        
        ! Activar banda de cajas hasta que la caja llena despeje completamente el sensor
        Set DO_DespacharCaja;
        WaitDI DI_SensorCaja, 0;
        Reset DO_DespacharCaja;
        WaitTime 0.5;
        ENDWHILE
        
    ENDPROC
    
    PROC ChequearHMI()
        ! Reiniciar contador de cajas y apagar el switch automáticamente
        IF HMI_ResetConteo THEN
            ContadorCajas := 0;
            HMI_ResetConteo := FALSE;
        ENDIF

        ! PARO: apaga bandas y ventosa mientras el switch Parar esté en TRUE
        IF HMI_Paro THEN
            HMI_Estado := "PARO";
            Reset DO_BandaTenedores;
            Reset DO_BandaCucharas;
            Reset DO_BandaCajas;
            Reset DO_Ventosa;
            WHILE HMI_Paro = TRUE DO
                IF HMI_ResetConteo THEN
                    ContadorCajas := 0;
                    HMI_ResetConteo := FALSE;
                ENDIF
                WaitTime 0.1;
            ENDWHILE
            Set DO_BandaTenedores;
            Set DO_BandaCucharas;
            Set DO_BandaCajas;
            HMI_Estado := "RUN";
        ENDIF

        ! PAUSA: detiene la secuencia mientras el switch Pausar esté en TRUE
        IF HMI_Pausar THEN
            HMI_Estado := "PAUSA";
            WHILE HMI_Pausar = TRUE DO
                IF HMI_ResetConteo THEN
                    ContadorCajas := 0;
                    HMI_ResetConteo := FALSE;
                ENDIF
                WaitTime 0.1;
            ENDWHILE
            HMI_Estado := "RUN";
        ENDIF
    ENDPROC
ENDMODULE
```

</details>

---

## 5. Interfaz Gráfica (HMI) en ScreenMaker

Se diseñó una interfaz en una sola pantalla para el **FlexPendant virtual** que permite operar y supervisar la celda en tiempo real:

- **Indicadores de sensores y actuadores:** `Cuchara Detectada`, `Tenedor Detectado`, `Caja en Posicion`, `Banda de Cucharas`, `Banda de Tenedores`, `Banda de Cajas` y `Gripper Activo`.
- **Estado de la caja actual:** 10 LEDs individuales (`T1–T5` para tenedores y `C1–C5` para cucharas) que se encienden en verde a medida que se llena cada compartimento.
- **Contadores y estado del sistema:** `Tenedores`, `Cucharas`, `Cajas` completadas, `Siguiente` compartimento (`T1..C5`), tiempo de **`Ciclo`** (`s`) y **`Estado`** (`RUN`, `PAUSA`, `PARO`).
- **Controles de operación (Switches):** **`INICIAR`**, **`PAUSAR`**, **`PARAR`** y **`Reiniciar Conteo`**.

> <img width="960" height="516" alt="image" src="https://github.com/user-attachments/assets/9f7f7fbd-43d8-4e40-8a8b-808d02ae87ba" />


---

## 6. Tiempo de Ciclo y Análisis Comparativo

- **Tiempo de ciclo simulado (por caja de 10 cubiertos):** **`84.788 s`** (~**8.48 s por cubierto**).
- **Estimación de tiempo manual:** Un operario humano entrenado tomando tenedores y cucharas de dos alimentadores, reorientándolos y acomodándolos en una caja de 10 divisiones suele tardar entre **1.5 s y 2.5 s por cubierto**, lo que equivale aproximadamente a **15 s – 25 s por caja** (excluyendo pausas por fatiga o relevos).

### Limitaciones de la simulación y observaciones técnicas
Aunque el tiempo simulado resultó mayor que la estimación manual, esto responde principalmente a **restricciones propias del entorno de simulación y no a la capacidad física real de un ABB IRB 1200**:
1. **Frecuencia de actualización de `SC_Ventosa` (`Timer = 0.1 s`):** El `LineSensor_2` de la ventosa actualiza su detección y ejecuta el enlace de posición cada **`0.1 s`** (`10 Hz`). Esto obliga a incluir esperas y aproximaciones más lentas para asegurar que el cubierto esté dentro del radio de detección durante el instante de muestreo.
2. **Pérdida de agarre a altas velocidades:** Al incrementar demasiado las velocidades de trayectoria (`v1000–v2500`), el robot cruzaba la zona de toma entre dos ciclos de actualización del sensor o antes de que `Attacher_2` pudiera ejecutarse, provocando que no agarrara los cubiertos (aunque los desplazamientos se vieran visualmente más fluidos y rápidos).
3. **Estabilidad física:** Con velocidades moderadas y zonas `fine` en toma y entrega, se logró una confiabilidad de agarre estable, sin colisiones y sin que las piezas atravesaran la banda al detener la estación.

En una **celda industrial real** (con sensor de vacío físico de respuesta en milisegundos y programación optimizada en paralelo con el avance de las bandas), el `IRB 1200` superaría ampliamente al operario humano, sosteniendo ciclos continuos sin fatiga y con repetibilidad constante.

---


