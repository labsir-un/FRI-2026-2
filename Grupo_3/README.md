# Celda robotizada para el paletizado de bultos de azúcar

*Universidad Nacional de Colombia*<br>
*Fundamentos de Robótica Industrial* – 2026-2S

Autores

- *Juan Andres Barrera Rodriguez* --- Jbarreraro
- *Juan Angelo Chaves Umbarila* --- jchavesu
- *Gloria Elizabeth Hernandez Ortega* --- glhernandezo-glitch

### [Video Funcionamiento Celda Robotizada](https://www.youtube.com/watch?v=qpkGmrQUAAM)


## Problema

En el paletizado manual, levantar y acomodar repetidamente bultos de azúcar de 50 kg expone al operario a lesiones por sobreesfuerzo y puede limitar el ritmo de la línea. El Reto 5 consiste en diseñar, alistar y simular en *RobotStudio* una celda que reciba los bultos de una banda, los apile sin interferencias y dé salida a la estiba completa de forma automática.

Cada bulto de azúcar mide 600 × 400 × 200 mm. Sobre una estiba de 1200 × 1000 mm caben cinco bultos por capa. El operario configura en la HMI hasta seis capas, para un total de 30 bultos, 1500 kg de azúcar y 1200 mm de altura sin contar la estiba.

### Patrón de estiba trabado

En las capas impares (1, 3 y 5), el robot coloca primero tres bultos longitudinales (P1, P2 y P3 a 0°) y luego dos transversales (P4 y P5 a 90°). En las capas pares (2, 4 y 6), *RAPID* activa *bCapaPar* e intercambia la ubicación de las dos filas. Así, las juntas quedan desplazadas de una capa a la siguiente y la carga se mantiene más estable durante el traslado en montacargas o por carretera.

## Solución propuesta

En la [celda simulada en *RobotStudio*][station], el controlador virtual *IRC5* coordina el movimiento del *ABB IRB 460* con dos transportadores de rodillos perpendiculares.

| Subsistema | Función en la celda |
| --- | --- |
| Manipulación | El robot sujeta cada bulto de azúcar por los costados con una pinza de dos mordazas y lo traslada desde la banda hasta la estiba. |
| Transporte y detección | Los *Smart Components* controlan las bandas de forma independiente. Un sensor lineal detiene cada bulto en el punto de recogida y avisa al controlador. La otra banda posiciona la estiba vacía y la retira al completar las capas programadas. |
| Control en *RAPID* | El controlador intercambia señales digitales con los *Smart Components*. A partir de un único punto enseñado sobre la estiba, *GetPackPosition()* calcula las 30 posiciones, el giro de la pinza y la altura de cada capa. |
| Supervisión y seguridad | Desde la HMI desarrollada en *ScreenMaker* para el *FlexPendant*, el operario configura las capas, consulta los conteos, inicia, pausa o detiene el ciclo y ordena el retorno a *Home*. El diseño del cerramiento perimetral toma como referencia las normas ISO 10218-1 e ISO 10218-2. |

La propuesta mecánica contempla un pedestal de 240 mm y una pinza con horquillas inferiores y prensador superior. Las horquillas pasan entre los rodillos para sostener el bulto sin rasgar el empaque. La estación simulada utiliza la pinza de dos mordazas descrita en la tabla y sitúa la base del robot a 800 mm del suelo.

<p align="center">
  <img src="Imagenes/Celda_Isometrico.png" alt="Vista isométrica del robot entre las dos bandas con una sola capa sobre la estiba" width="900"><br>
  <em>Figura 1. Vista isométrica de la celda con la primera capa de cinco bultos de azúcar.</em>
</p>

### Selección del robot

Se seleccionó el *ABB IRB 460-110/2.40*, un paletizador de cuatro ejes con mecanismo de paralelogramo cerrado y una repetibilidad de ±0,20 mm según la norma ISO 9283.

| Modelo ABB | Ejes | Carga útil | Alcance | Repetibilidad | Criterio de selección |
| --- | ---: | ---: | ---: | ---: | --- |
| *IRB 460-110/2.40* | 4 | 110 kg | 2,40 m | ±0,20 mm | Ofrece la capacidad de carga requerida, alta velocidad de paletizado y un tamaño compacto. |
| *IRB 660-180/3.15* | 4 | 180 kg | 3,15 m | ±0,05 mm | Su radio de giro y el espacio que ocupa son excesivos para una estiba de 1,2 m. |
| *IRB 6700-150/3.20* | 6 | 150 kg | 3,20 m | ±0,05 mm | Los dos ejes adicionales son innecesarios para el paletizado en plano y el consumo es mayor. |

La zona muerta interior del *IRB 460* tiene un radio aproximado de 742 mm. La muñeca admite giros de ±300°, suficientes para alternar entre 0° y 90° sin reconfigurar el robot.

##### Verificación de la carga útil

La masa estimada de la pinza, incluidos el acople y los actuadores, está entre 10 y 20 kg. Para dimensionar la carga se tomó el valor superior y se aplicó un factor de seguridad de 1,25 por el desplazamiento del azúcar dentro del bulto durante los arranques y frenados.

| Magnitud | Cálculo | Resultado |
| --- | --- | ---: |
| Carga estática en la brida | 50 kg del bulto + 20 kg de la pinza | 70 kg |
| Carga de diseño | 70 kg × 1,25 | 87,5 kg |
| Margen frente a la capacidad nominal | 110 kg − 87,5 kg | 22,5 kg |
| Porcentaje de capacidad disponible | 22,5 kg ÷ 110 kg × 100 | 20,45 % |

El margen se calculó con la capacidad nominal del robot. Para verificar la carga admisible en el diagrama del fabricante también se debe considerar la distancia del centro de gravedad del conjunto a la brida y la extensión del brazo durante el traslado.

### Diseño de planta y alistamiento de la celda

##### Layout de la celda

El robot se ubica entre las dos bandas perpendiculares. En el sistema de referencia global, la banda de bultos de azúcar (*Pack*) avanza en +X hasta el punto de recogida. La banda de estibas (*Pallet_conveyor*) avanza en +Y hasta el punto de paletizado y luego hacia la salida. El cerramiento delimita el área de trabajo y deja libres los pasos de entrada y salida.

<p align="center">
  <img src="Imagenes/Planta_Superior.png" alt="Vista superior del robot, el cerramiento y las dos bandas perpendiculares" width="600"><br>
  <em>Figura 2. Distribución en planta de la celda. La banda de bultos de azúcar aparece en vertical y la de estibas en horizontal.</em>
</p>

##### Sistemas de coordenadas de trabajo

En [*CalibData.mod*][calib] se definió un objeto de trabajo (*wobjdata*) para cada banda. Si cambia la ubicación de una banda, se puede recalibrar su sistema de referencia sin volver a enseñar los puntos programados en coordenadas locales.

| Objeto de trabajo | Origen X (mm) | Origen Y (mm) | Origen Z (mm) | Función |
| --- | ---: | ---: | ---: | --- |
| *Conveyor_Bultos* | 1000,43 | −650 | 300 | Define el punto de recogida al final de la banda, donde el sensor detiene el bulto de azúcar. |
| *Conveyor_Pallets* | 2250 | −1500 | 200 | Sirve de referencia para calcular las posiciones P1 a P5 y la altura de descarga de cada capa. |

En ambos casos, el cuaternión del marco de usuario es [0, −0.707107, 0.707107, 0], por lo que el eje Z positivo apunta hacia abajo. El marco del objeto conserva esa orientación respecto al de usuario, con cuaternión [1, 0, 0, 0].

##### Alistamiento de la celda

1. Abrir la [estación de *RobotStudio*][station] y conectar el controlador virtual *IRB460_110_240*.
2. Verificar la herramienta *Gripper* y los sistemas de referencia *Conveyor_Bultos* y *Conveyor_Pallets* definidos en [*CalibData.mod*][calib].
3. Verificar en [*Module1.mod*][rapid] que *TotalLayers* esté configurado en 6 para el ciclo completo. Comprobar que las zonas de recogida y paletizado estén libres. Al reiniciar la celda, un pulso de *MainReset* habilita el avance de ambas bandas.
4. Iniciar la simulación con *Play* y dar un pulso de *MainStart* para generar la primera estiba y el primer bulto de azúcar.

### Diseño de la herramienta

La pinza se diseñó en *SolidWorks 2026*. Una placa de acople fija la herramienta a la brida del robot. Cada mordaza tiene seis dedos que giran en conjunto para sujetar el bulto de azúcar por los costados. Se seleccionó acero inoxidable por su resistencia a la corrosión y facilidad de limpieza.

| Elemento | Dimensiones |
| --- | --- |
| Placa de acople | 560 × 450 mm, esquinas de radio 10 mm y espesor de 3 mm |
| Altura total del acople | 13 mm |
| Perfil de cada dedo | 265 × 180 mm, con 15 mm de espesor |
| Distribución de los dedos | Paso de 102 mm, 510 mm entre los centros extremos y desfase de 20 mm entre hileras |
| Conjunto en la postura exportada | ≈ 790 × 560 × 355 mm (ancho × largo × alto) |

El [ensamble](Gripper.SLDASM) incluye el [acople](Acople.SLDPRT) y los [dedos](Dedos.SLDPRT). En *RobotStudio* se utilizaron las geometrías [*Gripper.SAT*](Gripper.SAT) y [*Acople.SAT*](Acople.SAT) para definir un eslabón fijo y dos articulaciones de revolución con recorrido de 0° a 45°.

<table>
  <tr>
    <td align="center" width="50%"><img src="Imagenes/Gripper_Isometrico.png" alt="Vista isométrica de la pinza con las mordazas abiertas" width="100%"></td>
    <td align="center" width="50%"><img src="Imagenes/Gripper_Cerrado.png" alt="Vista de las dos hileras de dedos cerradas hacia el centro" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><em>Figura 3. Pinza abierta a 0° para rodear el bulto de azúcar.</em></td>
    <td align="center" valign="top"><em>Figura 4. Pinza cerrada a 45° para sujetar la carga por ambos lados.</em></td>
  </tr>
</table>

### *Smart Components*

### Alimentación y salida de material (*Conveyors*)

La banda de bultos de azúcar avanza a 300 mm/s y la de estibas a 200 mm/s. La lógica de control mantiene cada banda detenida hasta que el robot autoriza su avance. Así, la estiba permanece en posición mientras la otra banda entrega los bultos de azúcar uno a uno.

##### Banda de bultos de azúcar

1. Al iniciar el ciclo, la fuente genera el primer bulto de azúcar. Cuando pasa por el sensor intermedio (*NewPack*), la fuente crea el siguiente en la entrada de la banda.
2. El sensor de recogida (*PackIn*) detiene la banda al detectar el bulto de azúcar en el punto de toma y avisa al robot de que puede recogerlo.
3. Cuando el robot eleva la carga hasta la altura de transporte, la banda vuelve a avanzar. El siguiente bulto de azúcar se acerca al punto de toma mientras el robot deposita el anterior.

##### Banda de estibas

1. Al arrancar, la fuente coloca una estiba vacía en la banda. El sensor de posición (*Pallet_in*) detiene la banda cuando la estiba llega a la zona de paletizado.
2. La estiba permanece en posición durante la formación de las seis capas. Tras colocar el último bulto de azúcar, el robot vuelve a su posición de inicio y autoriza la salida de la estiba completa.
3. En la salida, un sensor de volumen identifica los bultos de azúcar y otro sensor (*Pallet_Out*) detecta la estiba. Cada sensor activa su propio componente de eliminación (*Sink*) para retirar de la simulación los objetos detectados. Al retirar la estiba, la fuente genera la siguiente y el ciclo se repite.

<table>
  <tr>
    <td align="center" width="50%"><img src="Imagenes/BandaBultos.png" alt="Tres bultos de azúcar sobre la banda de alimentación y la pinza abierta sobre el primero" width="100%"></td>
    <td align="center" width="50%"><img src="Imagenes/BandaPallets.png" alt="Estiba parcialmente cargada frente al robot sobre el transportador de rodillos" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><em>Figura 5. Banda de bultos de azúcar con la primera unidad en el punto de recogida.</em></td>
    <td align="center" valign="top"><em>Figura 6. Banda de estibas detenida mientras el robot forma la primera capa.</em></td>
  </tr>
</table>

### Agarre y liberación del bulto de azúcar (*Pick&Place*)

Durante el descenso, el sensor de la pinza (*GripperSensor*) detecta el bulto de azúcar y envía al robot la señal para detener la búsqueda. La misma detección inicia el cierre de las mordazas a 45° y acopla la carga a la pinza (*Attacher*) para que acompañe al robot durante el traslado.

En el punto de descarga, el robot ordena desacoplar el bulto de azúcar (*Detacher*) para que caiga sobre la estiba o la capa anterior. Cuando el sensor queda libre, las mordazas vuelven a la posición abierta de 0° para la siguiente recogida.

<p align="center">
  <img src="Imagenes/BultoAttach.png" alt="El robot sostiene un bulto de azúcar con las mordazas cerradas" width="425"><br>
  <em>Figura 7. Sujeción del bulto de azúcar durante el traslado hacia la estiba.</em>
</p>

### Señales de la lógica de estación

En *Station Logic*, los *Smart Components* informan al controlador cuándo hay una estiba o un bulto de azúcar en posición. El controlador utiliza estas señales para coordinar los movimientos del robot con el avance de las bandas.

| Origen | Destino | Función en el ciclo |
| --- | --- | --- |
| Estación · *MainStart* | *Conveyors* · *New_pallet* y *NewSugarPack* | Genera la primera estiba vacía y el primer bulto de azúcar. A partir de ahí, la alimentación continúa automáticamente. |
| Estación · *MainReset* | *Conveyors* · *Move_Conveyor* y *MovePackConveyor* | Permite al operario liberar ambas bandas si quedaron detenidas al reiniciar la simulación. |
| Controlador · *LocalReset* | *Conveyors* · *Move_Conveyor* y *MovePackConveyor* | Al arrancar *RAPID*, habilita ambas bandas después del movimiento inicial del robot. |
| *Conveyors* · *PalletArrive* | Controlador · *PalletIn* | Indica que la banda se detuvo con la estiba en posición. El robot puede iniciar la primera capa. La señal se desactiva al autorizar la salida. |
| *Conveyors* · *PackArrive* | Controlador · *LocalStart* | Permanece activa mientras el bulto de azúcar ocupa el punto de toma. El robot espera esta señal antes de descender. |
| *Pick&Place* · *DO_GripperSensor* | Controlador · *DI_GripperSensor* | Detiene el descenso a la altura en que la pinza detecta el bulto de azúcar para iniciar el agarre. |
| Controlador · *PackPicked* | *Conveyors* · *MovePackConveyor* | Una vez despejada la zona de recogida, permite acercar el siguiente bulto de azúcar sin esperar a que termine la descarga. |
| Controlador · *Pack_Release* | *Pick&Place* · *Pack_Realease* | Suelta el bulto de azúcar sobre la posición asignada en la capa para que el robot pueda retirar la pinza vacía. |
| Controlador · *NextPallet* | *Conveyors* · *Move_Conveyor* | Una vez completa la estiba y retirado el robot, pone en marcha la banda para despejar la zona de paletizado y recibir la siguiente estiba. |

### Descripción de la rutina

### Flujo de trabajo general

1. El robot va a la posición de inicio y espera la llegada de una estiba vacía.
2. Cuando llega un bulto de azúcar al punto de recogida, el robot desciende hasta detectarlo, lo sujeta y lo eleva.
3. La banda acerca el siguiente bulto de azúcar mientras el robot traslada y deposita el actual.
4. El robot repite la recogida y la descarga hasta colocar cinco bultos de azúcar. Para la capa siguiente, invierte la disposición de las filas.
5. Tras la sexta capa, el robot vuelve a la posición de inicio, libera la estiba y espera la siguiente.

<p align="center">
  <img src="Imagenes/Celda_6capas.png" alt="Vista isométrica de la estiba completa con seis capas antes de salir de la celda" width="890"><br>
  <em>Figura 8. Fin del ciclo de paletizado con 30 bultos de azúcar distribuidos en seis capas.</em>
</p>

### Descripción del código *RAPID* y funciones auxiliares - [Modulos completos](ModulosRapid) 

En el [pack&Go de la celda](Paletizado_FRI_2026_BARCHAHER_V4.rspag), *Module1.mod* controla la secuencia de paletizado y *HMI_Datos.mod* declara las variables persistentes que el robot comparte con la HMI. El operario define el número de capas en *N_capas*. Cada capa contiene cinco bultos de azúcar.

Al arrancar, *main()* pulsa *LocalReset*, inicializa la HMI, lleva el robot a *HomeOff* y llama a *EsperarInicio()*. Al salir de esta primera espera, pulsa *StartRoutine* una sola vez para generar la primera estiba y el primer bulto. Reanudar la producción desde la HMI conserva la carga existente.

Durante la producción, *main()* ejecuta un único bucle *WHILE TRUE*. En cada vuelta atiende primero *Reset conteo* y luego *Detener*. Si falta la estiba o el bulto, espera 0,1 s antes de volver a evaluar las órdenes y las entradas. Cuando ambos están en posición, procesa un bulto y registra en *tiempo_ciclo* los segundos transcurridos desde el cálculo de alturas hasta la retirada de la pinza, con una cifra decimal.

| Rutina | Función |
| --- | --- |
| *main()* | Incrementa *bulto_actual* después de cada descarga. Al completar cinco bultos, lo pone en cero y avanza *capa_actual*. Cuando esta supera *N_capas*, lleva el robot a *HomeOff*, pulsa *NextPallet* y suma una unidad a *estibas* al confirmar la salida. |
| *Home()* | Ejecuta un movimiento articular *MoveJ* hasta *HomeOff* respecto a *wobj0*. |
| *CalculateHeights()* | Fija la altura de transporte 500 mm por encima de la referencia de la capa, con un mínimo de 1600 mm sobre el suelo. Calcula *PickupOffset* y *PalletOffset* para mantener el punto central de la herramienta (TCP) a esa altura entre bandas. |
| *Pack_Picking()* | Desde *Pack_Approach*, ejecuta *SearchL* a 100 mm/s con un recorrido máximo de 400 mm en +Z de *Conveyor_Bultos*. Al detectar el bulto de azúcar, registra *pDeteccion*, eleva la carga y pulsa *PackPicked*. |
| *Palletizing()* | Llama a *GetPackPosition()* para obtener el destino del siguiente bulto de azúcar en la capa actual. Con *MoveL* lleva el TCP a 300 mm sobre el destino y luego a 150 mm (*ReleaseOffset*). Pulsa *Pack_Release* durante 0,3 s, espera 0,5 s y se retira. |
| *GetPackPosition()* | Aplica los desplazamientos de cada posición a *Pack1_Approach*. En las capas pares refleja las filas en Y. En las posiciones P4 y P5 gira la pinza 90° con *RelTool*. |
| *InicializarHMI()* | Limpia las órdenes, prepara la primera capa, configura las interrupciones de pausa y paro y deja la HMI en *LISTO*. |
| *EsperarInicio()* | Atiende *Ir a Home* mientras espera. Sale de la espera al recibir *Iniciar* o *Reset conteo*. |
| *ActualizarHMI()* | Marca la posición ocupada entre P1 y P5 e incrementa *bultos_estiba* y *bultos_total*. |
| *LimpiarCapaHMI()* | Desmarca las cinco posiciones y actualiza *bCapaPar* según el número de capa. |
| *RevisarPausaStop()* | Atiende *Detener* al volver al bucle principal. Cambia el estado a *DETENIDO*, lleva el robot a *HomeOff* y llama a *EsperarInicio()*. |
| *ResetProduccion()* | Lleva el robot a *HomeOff*. Si hay una estiba, la libera y espera su salida. Pone en cero los contadores de capa, bultos y estibas y el tiempo de ciclo. Deja P1 como siguiente posición y espera otra estiba. |

La pausa y el paro se atienden mediante interrupciones. Así, el operario puede pausar el movimiento antes de que termine la descarga.

| Interrupción | Activación y reanudación |
| --- | --- |
| *trPausa* | *IPers* detecta cambios en *bHMI_Pausa*. Cuando pasa a *TRUE*, la rutina guarda el estado anterior, ejecuta *StopMove* y muestra *PAUSA*. Al pulsar *Iniciar*, recupera el estado y reanuda la trayectoria con *StartMove*. |
| *trParo* | Cuando *DO_HMI_Paro* pasa a 1, *ISignalDO* activa la rutina. Esta ejecuta *StopMove*, muestra *PARO* y detiene el programa con *Stop*. Al reanudar la ejecución con *Play*, ejecuta *StartMove* y vuelve a *RUN*. |

##### Señales digitales del controlador

| Tipo | Señal | Uso en *RAPID* |
| --- | --- | --- |
| DI | *PalletIn* | En 1 indica que la estiba está en posición. Tras liberarla, *WaitDI* espera el valor 0 para confirmar su salida. |
| DI | *LocalStart* | En 1 indica que hay un bulto de azúcar en el punto de recogida. |
| DI | *DI_GripperSensor* | Detiene la búsqueda lineal al detectar el bulto de azúcar. |
| DO | *LocalReset* | Pulso de 0,3 s que habilita el avance de ambas bandas al iniciar *main()*. |
| DO | *StartRoutine* | Pulso inicial de 0,3 s que activa *New_pallet* y *NewSugarPack* en *Conveyors*. |
| DO | *PackPicked* | Reactiva la banda de bultos tras elevar la carga hasta la altura de transporte. |
| DO | *Pack_Release* | Pulso de 0,3 s en la posición de descarga. |
| DO | *NextPallet* | Pulso de 0,3 s que libera la estiba al completar la última capa o al reiniciar la producción con una estiba presente. |
| DO | *DO_HMI_Paro* | Activa la interrupción *trParo* desde el botón *Paro* de la HMI. |

### Cálculo de los offsets a partir de una posición enseñada

Para ubicar los 30 bultos de azúcar basta con enseñar un punto sobre la estiba. A partir de ese punto, el robot calcula los desplazamientos en X e Y necesarios para centrar la pinza en cada posición. El número de capa determina la altura de descarga.

##### Punto de referencia y altura de descarga

Para definir el punto enseñado (*Pack1_Approach*), se toma como referencia el primer bulto de azúcar alineado con la esquina inferior izquierda de la estiba. Como mide 400 × 600 mm en planta, su centro queda a 200 mm en −X y 300 mm en +Y desde esa esquina. El TCP se sitúa 250 mm por encima de la superficie.

En el sistema de referencia de la estiba (*Conveyor_Pallets*), la esquina está en [−633, 0, −162] mm y el punto enseñado queda en [−833, 300, −412] mm. Para dejar espacio entre bultos de azúcar, la posición de P1 en la primera capa se ajusta 20 mm en +X y 20 mm en −Y.

Cada capa eleva la referencia 200 mm, el espesor de un bulto de azúcar. Como el eje Z positivo apunta hacia abajo, esa altura se resta de la coordenada Z. Para evitar que las mordazas rocen los bultos de azúcar ya colocados, el robot suelta la carga con el TCP 150 mm por encima de la referencia de la capa.

<table>
  <tr>
    <td align="center" width="50%"><img src="Imagenes/Orientacion_CapasImpares.png" alt="Vista superior con tres bultos de azúcar en la fila inferior y dos en la superior" width="100%"></td>
    <td align="center" width="50%"><img src="Imagenes/Orientacion_CapasPares.png" alt="Vista superior con dos bultos de azúcar en la fila inferior y tres en la superior" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><em>Figura 9. Capas impares (1, 3 y 5). La fila de tres bultos de azúcar queda junto al borde inferior.</em></td>
    <td align="center" valign="top"><em>Figura 10. Capas pares (2, 4 y 6). La fila de tres bultos de azúcar pasa al borde superior.</em></td>
  </tr>
</table>

##### Capas impares (1, 3 y 5)

- En la fila más cercana al borde inferior, los bultos de azúcar P1, P2 y P3 ocupan 400 mm cada uno en X. Con 20 mm de holgura, sus centros quedan separados 420 mm.
- En la otra fila, el robot gira la pinza 90° para colocar P4 y P5. Cada uno ocupa 600 mm en X. Con 40 mm de holgura, sus centros quedan separados 640 mm.

En Y, la distancia entre los centros de las filas es de 500 mm, la suma de sus semianchos (300 + 200 mm). La primera fila queda a 280 mm del borde inferior y la segunda a 780 mm.

| Bulto de azúcar | ΔX (mm) | ΔY (mm) | Giro adicional |
| --- | ---: | ---: | ---: |
| P1 | +20 | −20 | 0° |
| P2 | −400 | −20 | 0° |
| P3 | −820 | −20 | 0° |
| P4 | −120 | +480 | 90° |
| P5 | −760 | +480 | 90° |

##### Capas pares (2, 4 y 6)

El robot intercambia las filas para que las juntas entre los bultos de azúcar queden desplazadas respecto a la capa anterior. Cada uno conserva su posición en X y su orientación. En Y, la distancia se mide desde el borde opuesto.

Como la estiba mide 1000 mm en Y, la fila de tres bultos de azúcar pasa de 280 a 720 mm del borde inferior (1000 − 280). La fila de dos pasa de 780 a 220 mm. Al restar los 300 mm de la referencia enseñada, se obtienen los desplazamientos de +420 y −80 mm.

| Bulto de azúcar | ΔX (mm) | ΔY (mm) | Giro adicional |
| --- | ---: | ---: | ---: |
| P1 | +20 | +420 | 0° |
| P2 | −400 | +420 | 0° |
| P3 | −820 | +420 | 0° |
| P4 | −120 | −80 | 90° |
| P5 | −760 | −80 | 90° |

Por ejemplo, P4 de la segunda capa queda 120 mm en −X, 80 mm en −Y y 200 mm por encima del punto enseñado. Su referencia es [−953, 220, −612] mm. El robot gira la pinza 90° y suelta el bulto de azúcar con el TCP 150 mm más arriba, en [−953, 220, −762] mm.

### Tiempo de ciclo y comparación con el paletizado manual

El ciclo robotizado duró 415 s (6 min 55 s) desde la entrada de la estiba vacía hasta su salida con 30 bultos de azúcar distribuidos en seis capas de cinco. Como se midió el ciclo completo, los tiempos acumulados de las capas intermedias se estimaron a partir del promedio de 69,17 s por capa (415 s ÷ 6).

##### Estimación del tiempo de paletizado manual

Se tomaron como referencia los tiempos observados en el [video de paletizado manual](https://www.youtube.com/watch?v=Rc_ex-SLkuM). Para la comparación se consideraron los mismos 30 bultos de azúcar y la misma disposición por capas que en la celda robotizada.

En el video se observó que colocar un bulto de azúcar toma aproximadamente 15 s. Por tanto, cada una de las tres primeras capas requiere unos 75 s (5 × 15 s). Después de completar la tercera capa, el operario debe accionar manualmente el elevador antes de iniciar la cuarta, la quinta y la sexta. Cada ajuste añade 25 s, por lo que el tiempo estimado para cada una de las tres últimas capas es de 100 s.

| Capa | Bultos de azúcar acumulados | Ajuste del elevador (s) | Tiempo manual por capa (s) | Manual acumulado (s) | Robotizado acumulado (s) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 5 | 0 | 75 | 75 | 69,17 |
| 2 | 10 | 0 | 75 | 150 | 138,33 |
| 3 | 15 | 0 | 75 | 225 | 207,50 |
| 4 | 20 | 25 | 100 | 325 | 276,67 |
| 5 | 25 | 25 | 100 | 425 | 345,83 |
| 6 | 30 | 25 | 100 | 525 | 415,00 |

El tiempo manual estimado es de 525 s (8 min 45 s). De ese total, 450 s corresponden a la colocación de los 30 bultos de azúcar (30 × 15 s) y 75 s a los tres ajustes del elevador (3 × 25 s).

##### Comparación de tiempos

| Indicador | Paletizado manual | Paletizado robotizado | Ahorro estimado |
| --- | ---: | ---: | ---: |
| Tiempo por estiba (s) | 525,00 | 415,00 | 110,00 |
| Tiempo promedio por capa (s) | 87,50 | 69,17 | 18,33 |
| Tiempo promedio por bulto de azúcar (s) | 17,50 | 13,83 | 3,67 |

El ahorro estimado es de 110 s (1 min 50 s) por estiba, equivalente a una reducción del 20,95 % respecto al proceso manual (110 ÷ 525 × 100).

Los promedios incluyen todas las operaciones consideradas en cada proceso. El ciclo robotizado incluye la entrada y la salida de la estiba. La estimación manual cubre la colocación de los bultos de azúcar y los ajustes del elevador.

[station]: Paletizado_FRI_2026_BARCHAHER/Station/Paletizado_FRI_2026_BARCHAHER.rsstnx
[rapid]: Paletizado_FRI_2026_BARCHAHER/Controller%20Data/IRB460_110_240/RAPID/TASK1/PROGMOD/Module1.mod
[calib]: Paletizado_FRI_2026_BARCHAHER/Controller%20Data/IRB460_110_240/RAPID/TASK1/PROGMOD/CalibData.mod



## Diagramas de flujo y descripción de la interfaz HMI

---

## 1. Diagramas de flujo

La lógica de la celda se documenta en tres diagramas:

1. **Diagrama general de la celda:** muestra cómo se coordinan las bandas, los sensores, el robot y la HMI.
2. **Diagrama del robot:** el programa principal (`main`) del módulo `Module1`.
3. **Subrutinas del robot:** el detalle de la toma, la colocación, la pausa/detención y el paro.

El ciclo se organiza en **tres lazos anidados**:

| Lazo | Se repite | Termina cuando |
|---|---|---|
| Bulto | Por cada bulto: tomar, calcular destino, dejar | Se completan los 5 bultos de la capa |
| Capa | Por cada capa de la estiba | Se completan las `N_capas` configuradas en la HMI |
| Estiba | Por cada estiba | Se pulsa Detener en la HMI |

### 1.1 Diagrama de flujo general de la celda

![Diagrama general](Imagenes/Diagrama_general.png)

**Descripción de los pasos**

| Paso | Qué ocurre | Señal / variable |
|---|---|---|
| 1 | El operario ajusta el número de capas por estiba (1 a 6) y pulsa **Iniciar** en la HMI | `N_capas`, `bHMI_Start` |
| 2 | El robot se ubica en su posición de reposo (Home) | — |
| 3 | El programa espera a que haya una estiba vacía en la zona de llenado. Si no la hay, la banda de estibas la trae | `PalletIn = 1` |
| 4 | El programa espera a que llegue un bulto al final de la banda. El sensor detiene la banda mientras el robot lo toma | `LocalStart = 1` |
| 5 | **Toma (pick):** el robot baja con una búsqueda lineal (`SearchL`) hasta que el sensor de la garra detecta el bulto | `DI_GripperSensor` |
| 6 | La garra sujeta el bulto (Attacher) y el robot sube a la altura de transporte, calculada según la capa para no chocar con la pila | `PackPicked` |
| 7 | Calcula la posición de destino: capa, posición P1 a P5, patrón espejado en capas pares y giro de 90° en P4 y P5 | `capa_actual`, `bulto_actual` |
| 8 | **Entrega (place):** baja a velocidad reducida, suelta el bulto (Detacher) y sube | `Pack_Release` |
| 9 | Actualiza la HMI: posición en verde, bultos, total, tiempo de ciclo y siguiente posición | `bP1…bP5`, `bultos_estiba`, `bultos_total`, `tiempo_ciclo`, `siguiente_pos` |
| 10 | Revisa si el operario pidió **Pausa** o **Detener**. Se revisa en este punto, con el bulto ya soltado, para no detener el robot con carga a mitad de trayectoria | `bHMI_Pausa`, `bHMI_Stop` |
| 11 | ¿Capa completa (5 bultos)? Si no, vuelve al paso 4 (**lazo bulto**) | `bulto_actual` |
| 12 | ¿Estiba completa? Si no, pasa a la siguiente capa y vuelve al paso 4 (**lazo capa**). Las posiciones vuelven a gris y se indica si la capa es par | `capa_actual`, `bCapaPar` |
| 13 | Estiba completa: el robot va a Home y envía un pulso para que la banda saque la estiba llena. Espera a que salga | `NextPallet`, `PalletIn = 0` |
| 14 | Suma una estiba al contador, reinicia la capa y vuelve al paso 3 (**lazo estiba**) | `estibas` |
| Paro | En cualquier momento, el botón **Paro** activa una interrupción que detiene el robot al instante | `DO_HMI_Paro` |

### 1.2 Diagrama de flujo del robot (`main`)

![Diagrama del robot](Imagenes/Diagrama_robot.png)

**Descripción**

- **Inicio:** `main` envía un pulso de `LocalReset` (reinicia la lógica de las bandas), ejecuta `InicializarHMI` (pone las órdenes en FALSE, las posiciones en gris, conecta la interrupción del paro y deja el estado en LISTO) y lleva el robot a Home.
- **EsperarInicio:** el programa queda a la espera del botón Iniciar. Mientras espera atiende **Ir a Home** y **Reset conteo**.
- **Lazo de estiba (`WHILE TRUE`):** espera la estiba (`PalletIn`), valida que `N_capas` esté entre 1 y 6 y reinicia capa y bulto.
- **Lazo de capa (`capa_actual <= N_capas`)** y **lazo de bulto (`bulto_actual < 5`):** por cada bulto espera `LocalStart`, arranca el reloj, calcula alturas (`CalculateHeights`), toma (`Pack_Picking`), coloca (`Palletizing`), detiene el reloj, actualiza la HMI (`ActualizarHMI`) y revisa pausa o detención (`RevisarPausaStop`).
- **Fin de estiba:** estado CAMBIO ESTIBA, Home, pulso `NextPallet`, espera `PalletIn = 0`, suma la estiba y reinicia la capa.

### 1.3 Subrutinas del robot

![Subrutinas](Imagenes/Subrutinas.png)

| Subrutina | Función | Detalles |
|---|---|---|
| `Pack_Picking` | Toma el bulto de la banda | Aproximación a v1000 y v500 con zona `fine`; búsqueda `SearchL` a v100 hasta `DI_GripperSensor`; subida a v300 y v1000; pulso `PackPicked` |
| `Palletizing` + `GetPackPosition` | Calcula la posición y deja el bulto | Posición = referencia `Pack1_Approach` + desplazamientos de la tabla P1…P5 con `Offs`. Z baja 200 mm por capa. En capa par Y = 400 − Y (espejo). En P4 y P5 gira 90° con `RelTool`. Bajada final a v300 `fine` y pulso `Pack_Release` |
| `CalculateHeights` | Altura de transporte | Altura de la capa + 500 mm de holgura, con un mínimo de 1600 mm, para pasar por encima de la pila |
| `RevisarPausaStop` / `EsperarInicio` | Órdenes de la HMI | **Detener:** estado DETENIDO, va a Home y espera Iniciar. **Pausar:** estado PAUSA y espera Iniciar sin moverse. Al reanudar continúa donde iba |
| `ActualizarHMI` / `LimpiarCapaHMI` | Variables de la pantalla | Marca la posición llena, suma bultos y total; al cambiar de capa pone P1…P5 en gris y actualiza `bCapaPar` |
| `TRAP trParo` | Paro inmediato | Se dispara cuando `DO_HMI_Paro` pasa a 1. `StopMove` detiene el robot al instante, estado PARO y `Stop`. Con Play continúa (`StartMove`) |

> Las posiciones de la estiba se **calculan** en el programa a partir de una referencia y desplazamientos (`Offs`, `RelTool`), no se enseñan una por una, como pide el enunciado.

---

## 2. Interfaz HMI (ScreenMaker)

### 2.1 Descripción general

La interfaz se desarrolló en **ScreenMaker** (RobotStudio) y se ejecuta en el **FlexPendant** del controlador IRC5 como la aplicación **HMI_R5 App** (menú ABB del FlexPendant). Ocupa **una sola pantalla** dividida en tres zonas.

![Captura de la HMI](Imagenes/HMI_Captura.png)
*(Insertar aquí la captura de la HMI en funcionamiento.)*

### 2.2 Zonas de la pantalla

**Zona 1 – Estiba actual (izquierda)**

| Elemento | Muestra | Enlace |
|---|---|---|
| Rectángulos P4, P5 (arriba, horizontales) y P1, P2, P3 (abajo, verticales) | Gris = posición libre, verde = posición con bulto. Su disposición reproduce el patrón de capa impar del enunciado | `bP1` … `bP5` |
| Capa | Capa que se está armando | `capa_actual` |
| Bultos | Bultos colocados en la estiba actual | `bultos_estiba` |
| LED Capa par | Encendido en capas pares (patrón espejado) | `bCapaPar` |
| Capas por estiba | **Parámetro configurable** (1 a 6). El operario lo cambia desde el FlexPendant | `N_capas` |

**Zona 2 – Control del ciclo (arriba derecha)**

| Botón | Acción | Implementación |
|---|---|---|
| Iniciar | Arranca el ciclo o lo reanuda tras una pausa o detención | Escribe `bHMI_Start = TRUE` |
| Pausar | El robot termina de soltar el bulto actual y se queda quieto | Escribe `bHMI_Pausa = TRUE` |
| Detener | El robot termina el bulto actual, va a Home y se detiene (parada controlada) | Escribe `bHMI_Stop = TRUE` |
| Ir a Home | Lleva el robot a Home (con el ciclo detenido) | Escribe `bHMI_Home = TRUE` |
| Reset conteo | Pone en cero total, estibas y tiempo de ciclo (pide confirmación) | Escribe `bHMI_Reset = TRUE` |
| Paro | Detiene el robot **al instante**, sin terminar el movimiento | Pulso de 500 ms en la señal `DO_HMI_Paro`, que dispara una interrupción en RAPID |

**Zona 3 – Señales y contadores (abajo derecha)**

| LED | Señal | Significado |
|---|---|---|
| Bulto listo | `LocalStart` | Hay un bulto en el punto de recogida |
| Banda bultos | `Next_Pack` | Orden a la banda de bultos |
| Estiba lista | `PalletIn` | Hay una estiba en posición de llenado |
| Banda estibas | `NextPallet` | Orden para evacuar la estiba llena |
| Sensor garra | `DI_GripperSensor` | El sensor de la garra detecta el bulto |

| Contador | Variable |
|---|---|
| Estado (LISTO, ESPERA ESTIBA, ESPERA BULTO, RUN, PAUSA, DETENIDO, CAMBIO ESTIBA, PARO) | `estado` |
| Estibas completadas | `estibas` |
| Siguiente posición | `siguiente_pos` |
| Tiempo de ciclo del último bulto [s] | `tiempo_ciclo` |
| Total de bultos paletizados | `bultos_total` |

La pantalla se actualiza después de cada bulto, cuando el programa ejecuta `ActualizarHMI`.

### 2.3 Implementación

- **Variables compartidas:** se declararon como `PERS` en un módulo propio, `HMI_Datos`, separado del programa del robot. Así la HMI y el programa leen y escriben los mismos datos sin mezclar el código.
- **Órdenes de los botones:** cada botón escribe `TRUE` en su variable mediante el evento *Click* (acción "Escribir un dato de RAPID"), usando una variable de aplicación `vTrue`. El programa la lee en un punto seguro y la regresa a `FALSE`.
- **Paro:** como debe actuar de inmediato, usa una señal digital (`DO_HMI_Paro`) y una interrupción `ISignalDO` en RAPID. El pulso dura 500 ms (variable de aplicación `vPulso`).
- **Posiciones P1…P5:** son botones con **varios estados** (`AllowMultipleStates`). El estado False tiene fondo gris y el True fondo verde, y su propiedad `SelectedStateValue` está enlazada a `bP1…bP5`.
- **LEDs:** control *Led* con la propiedad `Value` enlazada a cada señal.
- **Etiquetas de valores:** control *TpsLabel* con la propiedad `Text` enlazada a cada variable.
- **Capas por estiba:** control *NumEditor* enlazado a `N_capas`, con rango 1 a 6 y sin decimales.





