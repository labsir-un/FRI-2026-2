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

Cálculo de capas y mosaico: Se implementó la rutina CalcularPosicion para determinar dinámicamente las coordenadas de colocación (x, y, z) y orientación a lo largo de las cinco capas del paletizado sobre la estiba de $1200 x 1000 mm.

Refinamiento de offsets y seguridad: Se ejecutaron iteraciones empíricas en simulación ajustando las alturas de aproximación, los offsets de holgura (clearance) en la toma y depósito de los bultos, y los desplazamientos de transición para eliminar interferencias entre el Griper_Dedos, las cajas adyacentes y los rodillos, manteniendo la trayectoria dentro del volumen alcanzable del IRB 460.

Interfaz de operación (FlexPendant HMI): Se configuró un panel de control en el FlexPendant virtual con los botones Iniciar (arranque de la secuencia automática de paletizado) e Ir a home (retorno controlado del manipulador a su posición de reposo).

Breve explicación de qué hace la herramienta, qué problema resuelve y qué robot o entorno utiliza.

## Estructura de Archivos
- `archivo_principal`: Descripción breve de su función.
- `carpeta_extra/`: Contenido de la carpeta.

## Requisitos e Instalación
- Software necesario (ej. MATLAB, ABB RobotStudio, Python, etc.).
- Pasos para ejecutar la herramienta.

## Resultados / Evidencias
Descripción de las pruebas realizadas o resultados obtenidos.
