# Grupo 6

**Proyecto:** Reto 5 John Edilson Rodriguez Zabala

**Integrantes:** jorodiguezz

## Descripción de la solución creada, el alistamiento de la celda y los elementos modelados, a manera de bitácora del desarrollo del proyecto. 

1. Alcance y elección del manipulador

Se implementó una celda virtual de paletizado de cinco capas en ABB RobotStudio orientada a manipular bultos de   600 x 400 x 200 mm y conformar una estiba estándar de 1200 x 1000 mm. En cada bulto se configuro la física del material para garantizar 50kg de peso.

Para la estación se seleccionó el robot paletizador ABB IRB 460, adecuado por su cinemática de 4 grados de libertad para ciclos de carga y descarga vertical. Durante el alistamiento inicial se ajustó la elevación de la base del manipulador y las configuraciones articulares dentro del entorno virtual para evitar colisiones mecánicas y prevenir errores de límite de alcance en el espacio de trabajo (2400mm) (específicamente la condición de error 50027 en las cotas extremas de las capas superiores).

2. Alistamiento de la celda y elementos modelados
   
El entorno de simulación se construyó integrando geometría parametrizada y componentes inteligentes (SmartComponents):

Estiba y bultos fueron modelaron unidades de carga (bultos) con dimensiones de 600 x 400 x 200 mm y una estiba de destino de 1200 x 1000 mm. La generación automática de los bultos sobre la línea de alimentación se gestionó mediante un bloque Source acoplado a PhysicsControl.

Sistema de transporte (bandas y rodillos): Se dispusieron bandas transportadoras de alimentación y salida junto con sensores de detección y desplazamiento lineal. La lógica de avance, frenado y confirmación de presencia de cada bulto se estructuró mediante señales de SmartComponents enlazando LineSensor, LinearMover, VolumeSensor y compuertas lógicas (LogicGate).

Herramienta de extremo de brazo (EFAT / Gripper):

Prueba inicial: Se importó y evaluó un gripper de horquillas (Gripper_Horquillas), pero su geometría presentó interferencias con el paso entre los rodillos de la banda de alimentación al momento de la recolección.

Solución definitiva: Se diseñó y creó un mecanismo articulado propio denominado Griper_Dedos, compuesto por tres eslabones principales (BaseLink, Link_Izq y Link_Der). Esta geometría permitió la inserción y el cierre entre los rodillos de la banda sin colisionar con la estructura de transporte.

Lógica de agarre y liberación: La sujeción física virtual del bulto en el efector final se controló vinculando el mecanismo con los bloques Attacher y Detacher dentro de la red de señales del componente inteligente.

3. Programación RAPID, ajuste de trayectorias e interfaz HMI
   
La secuencia de operación se centralizó en el módulo RAPID Module1, estructurado de forma paramétrica para facilitar ajustes sin reescribir la rutina base:

Cálculo de capas y mosaico: Se implementó la rutina CalcularPosicion para determinar dinámicamente las coordenadas de colocación (x, y, z) y orientación a lo largo de las cinco capas del paletizado sobre la estiba de 1200 x 1000 mm.

Refinamiento de offsets y seguridad: Se ejecutaron iteraciones empíricas en simulación ajustando las alturas de aproximación, los offsets de holgura (clearance) en la toma y depósito de los bultos, y los desplazamientos de transición para eliminar interferencias entre el Griper_Dedos, las cajas adyacentes y los rodillos, manteniendo la trayectoria dentro del volumen alcanzable del IRB 460.

Interfaz de operación (FlexPendant HMI): Se configuró un panel de control en el FlexPendant virtual con los botones Iniciar (arranque de la secuencia automática de paletizado) e Ir a home (retorno controlado del manipulador a su posición de reposo).

Breve explicación de qué hace la herramienta, qué problema resuelve y qué robot o entorno utiliza.


## Diagrama de flujo de las acciones del robot, con sus respectivas descripciones.


<img width="2720" height="1530" alt="diagrama flujo" src="https://github.com/user-attachments/assets/efec8cab-495b-457b-b6e2-9ad6566cde97" />

Descripción de cada etapa

1. Inicio e inicialización: El robot ABB IRB 460 arranca el programa en Module1, reinicia los contadores de bulto y capa, verifica que el mecanismo Griper_Dedos esté abierto y se posiciona en el punto seguro Home.

2. Evaluación de comandos HMI (FlexPendant): El controlador permanece en espera leyendo las señales de la interfaz de operación:

   Si se activa Ir a home, el robot retorna de forma controlada a la posición de reposo y reinicia el estado de espera.
   Si se activa Iniciar, el sistema entra en el ciclo automático de paletizado.
   
3. Verificación de presencia de carga: El programa consulta el estado lógico proveniente de los SmartComponents de la banda de alimentación (LineSensor y VolumeSensor procesados mediante LogicGate) hasta confirmar que un bulto de 600 x 400 x 200 mm se encuentra detenido en la zona de toma.

4. Aproximación a recogida: El manipulador se desplaza a un punto sobre la banda con un offset en el eje Z para garantizar holgura vertical y evitar colisiones con el bulto o los rodillos.
   
5. Descenso e inserción: El robot baja verticalmente hasta la cota de agarre, ubicando los eslabones Link_Izq y Link_Der del Griper_Dedos en los espacios libres entre los rodillos de la banda.
  
6. Sujeción: Se ejecuta el cierre del Griper_Dedos y se dispara la señal del bloque Attacher para acoplar físicamente el bulto al efector final en la simulación.

7. Ascenso de seguridad: El manipulador eleva la carga verticalmente hasta el plano de transición definido por el offset de holgura, liberando la estructura de la banda.

8. Cálculo de destino (CalcularPosicion): El programa invoca la rutina paramétrica CalcularPosicion, que determina las coordenadas x, y, z y la orientación correspondientes en la estiba de 1200 x 1000 mm según el número de bulto y la capa actual (1 a 5).

9. Aproximación a estiba: El robot se traslada hacia la vertical de la posición calculada manteniendo un offset superior para evitar interferencias con las cajas ya depositadas y respetando los límites de alcance del IRB 460 (previniendo el error 50027)

10. Descenso a cota de depósito: Movimiento lineal descendente hasta posicionar la carga sobre la superficie de la estiba o de la capa inferior.
    
11. Liberación: Se acciona la apertura del Griper_Dedos y se activa el bloque Detacher para soltar el bulto sobre la estiba.

12. Retiro y actualización: El manipulador asciende verticalmente a una altura segura e incrementa los contadores de control del mosaico y de capa.
 
13. Evaluación de fin de ciclo:

       No completado: Si faltan bultos por ubicar dentro de las 5 capas, el flujo regresa al estado de verificación del siguiente bulto.

       Completado: Al finalizar la quinta capa, el robot ejecuta el retorno a Home y concluye el ciclo automático.


## Descripción y modelo de la herramienta diseñada (TCP y funcionamiento en la simulación).


<img width="792" height="438" alt="image" src="https://github.com/user-attachments/assets/cf5a2f13-46fb-4531-977d-eeae478d55ae" />


1. Arquitectura y creación de la herramienta (Griper_Dedos)
   
Tras descartar el efector importado Gripper_Horquillas por interferencias con los rodillos de la banda de alimentación, se modeló un mecanismo articulado propio en ABB RobotStudio compuesto por tres eslabones:

   BaseLink (placa superior / base de montaje): Placa diseñada para acoplarse directamente a la brida (tool0) del ABB IRB 460 y soportar     los actuadores/dedos.

   Medidas de la placa superior: [Largo] × [Ancho] × [Espesor] mm (ajustar con los valores exactos usados en Create Box/Cylinder o en el     CAD).
   
   Proceso de creación: Se generó la geometría sólida de la placa base alineada al sistema de coordenadas local, se modelaron los dos        dedos (Link_Izq y Link_Der) dimensionados para encajar entre los rodillos sin colisionar, y se ensamblaron como mecanismo mediante        Modeling > Create Mechanism definiendo las juntas prismáticas de apertura/cierre y los límites de carrera.
   
Link_Izq y Link_Der: Eslabones móviles simétricos que sujetan lateralmente los bultos de $600 \times 400 \times 200\text{ mm}$ y permiten la inserción entre los rodillos de la banda y el depósito en la estiba de $1200 \times 1000\text{ mm}$ sin interferir con cajas adyacentes.

2. Definición del TCP (Tool Center Point)

El TCP se ubicó en el eje central de simetría de Griper_Dedos, en el punto medio entre Link_Izq y Link_Der a la altura de contacto con el bulto, con el eje $Z$ perpendicular a la brida. Esta referencia permite que la rutina CalcularPosicion en Module1 apunte directamente al centro geométrico de cada bulto y simplifique los offsets verticales de aproximación y retiro.

3. Funcionamiento en simulación (SmartComponent)
   
Agarre (Attacher): Al detectar el bulto (LineSensor / VolumeSensor), el robot desciende, cierra Link_Izq y Link_Der y activa Attacher para acoplar el bulto al TCP.

Liberación (Detacher): En la coordenada destino de cada una de las 5 capas, abre los dedos y dispara Detacher para soltar la carga sobre la estiba bajo la física de la celda.

Holguras (clearance): Cada ciclo incluye offsets verticales previos y posteriores para liberar completamente la zona de rodillos o las cajas vecinas antes de desplazarse horizontalmente.

## Descripción y capturas de la interfaz gráfica (HMI) desarrollada en ScreenMaker.

La interfaz de usuario (HMI_Reto5) se diseñó en ABB ScreenMaker para ejecutarse en el FlexPendant virtual del controlador. Su función es supervisar el estado del paletizado en tiempo real y permitir al operador controlar el ciclo sin modificar el código RAPID.

1. Controles de operación y configuración
Todos los botones y campos de entrada están vinculados directamente a variables persistentes (PERS) definidas en Module1:

Iniciar (bIniciar): Arranca el ciclo automático de paletizado (EjecutarEstiba). También se utiliza para reanudar el proceso cuando se encuentra en pausa (bPausar := FALSE).

Pausar (bPausar): Activa la interrupción inmediata TRAP trPausa, deteniendo el movimiento del robot (StopMove) y apagando las bandas (DO_BandaBultos y DO_BandaEstibas) sin perder el punto de la trayectoria ni duplicar bultos.

Ir a home (bIrHome): Detiene la banda de alimentación, limpia el candado bBultoEnBanda, aborta el ciclo actual de forma segura y retorna el manipulador ABB IRB 460 a la posición pHome.

Reiniciar (bReiniciar): Restablece a cero el contador de estibas terminadas (nEstibas), apaga los indicadores de capa y actualiza los textos de progreso y tiempo de ciclo.

Selector de capas (nCapasEstiba): Permite definir la altura de la estiba entre 1 y 5 capas (saturado por seguridad dentro de main() con maxCapas := 5).

2. Monitoreo en tiempo real y visualización de capa
La pantalla despliega las métricas operativas actualizadas durante la ejecución:

Estado del sistema (sEstado): Indica la condición operativa actual (RUN, PAUSE, WAIT, HOME o STOP).

Contadores y progreso: Muestra el avance de capas (sCapaTxt, ej. 1 / 5), el total de bultos colocados (sBultosTxt, ej. 5 / 25), el acumulado de estibas evacuadas (nEstibas) y el identificador del siguiente bulto del mosaico (sSiguiente, P1 a P5).

Tiempo de ciclo (sCiclo): Despliega la duración en segundos del último ciclo de pick-and-place medido con el reloj interno relojCiclo.

Mapa visual de la capa actual (bPos1 – bPos5): Cinco indicadores booleanos que se encienden de forma progresiva al momento en que Griper_Dedos sujeta cada bulto (MarcarPosicion pos) y se limpian al iniciar una nueva capa (LimpiarCapa).

### Interfaz Gráfica de Operación (`HMI_Reto5`)

<img width="1078" height="611" alt="WhatsApp Image 2026-12-16 at 6 49 03 PM (1)" src="https://github.com/user-attachments/assets/5790f9e2-17cc-4c78-8529-346347da9157" />


| Sección en pantalla | Elemento / Indicador | Variable / Señal en `Module1` | Función |
| :--- | :--- | :--- | :--- |
| **Estiba Actual** | Bloques `P1` – `P5` | `bPos1` – `bPos5` | Muestra qué posiciones de la capa ya fueron recogidas/colocadas. |
| **Estiba Actual** | `Capa` / `Bultos` | `sCapaTxt` / `sBultosTxt` | Progreso numérico de la estiba actual. |
| **Estiba Actual** | `Capas por Estiba` | `nCapasEstiba` | Selector de altura de estiba (rango permitido: 1 a 5). |
| **Control del Ciclo** | `Iniciar` / `Pausar` | `bIniciar` / `bPausar` | Arranque, reanudación e interrupción inmediata (`TRAP trPausa`). |
| **Control del Ciclo** | `Ir a Home` / `Reiniciar Conteo` | `bIrHome` / `bReiniciar` | Retorno seguro a `pHome` y reinicio de contadores. |
| **Señales y Contadores** | LEDs `0` / `1` | `DI_SensorBulto`, `DO_BandaBultos`, `DI_SensorEstiba`, `DO_BandaEstibas`, `DO_Gripper` | Estado en tiempo real de sensores, bandas y efector final. |
| **Señales y Contadores** | `Estibas`, `Siguiente`, `Ciclo`, `Estado` | `nEstibas`, `sSiguiente`, `sCiclo`, `sEstado` | Métricas de producción, tiempo de ciclo y estado del controlador (`HOME`, `RUN`, `PAUSE`, `WAIT`). |





## Estructura de Archivos
- `archivo_principal`: Descripción breve de su función.
- `carpeta_extra/`: Contenido de la carpeta.

## Requisitos e Instalación
- Software necesario (ej. MATLAB, ABB RobotStudio, Python, etc.).
- Pasos para ejecutar la herramienta.

## Resultados / Evidencias
Descripción de las pruebas realizadas o resultados obtenidos.
