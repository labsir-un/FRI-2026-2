MODULE MainModule
    !=====================================================================
    ! Proyecto Final Robotica 2026-II - Reto 2: Tending de maquina CNC
    ! Robot: IRB 1600-10/1.45  |  Herramienta: tGripper
    ! HMI: pantalla ScreenMaker "Reto CNC" en el FlexPendant, enlazada a las
    !      variables PERS de este modulo (bMarcha, bPausa, bIrHome, nTiempoMec, ...)
    ! Entre etapas pasa por Home para mantener una configuracion normal del brazo
    ! Ciclo: tomar cilindro -> abrir puerta -> dejar en cama -> cerrar
    !        -> mecanizado (espera) -> abrir -> retirar -> cerrar
    !        -> dejar en bandeja (A1..B3) -> cambiar bandeja si esta llena
    !=====================================================================

    !--- Herramienta: TCP entre los dedos, 130 mm desde la brida
    PERS tooldata tGripper:=[TRUE,[[0,0,130],[1,0,0,0]],[1,[0,0,50],[1,0,0,0],0,0,0]];

    !--- Objetos de trabajo (uno por banda, maquina y contenedor)
    ! Banda de material: origen en el centro del cilindro detenido, sobre la banda
    PERS wobjdata wobjBandaMat:=[FALSE,TRUE,"",[[350,750,750],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];
    ! CNC: origen en la zona delantera de la cama (limite de alcance del robot)
    PERS wobjdata wobjCNC:=[FALSE,TRUE,"",[[925,-225,800],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];
    ! Puerta: origen en el centro de la manija con la puerta cerrada
    PERS wobjdata wobjPuerta:=[FALSE,TRUE,"",[[657.5,-455,1030],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];
    ! Bandeja: origen en el centro de la posicion A1, sobre la bandeja
    PERS wobjdata wobjBandeja:=[FALSE,TRUE,"",[[250,-850,770],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];

    !--- Posiciones base (gripper apuntando hacia abajo: q = [0,0,1,0])
    CONST jointtarget jHome:=[[0,-30,30,0,60,0],[9E9,9E9,9E9,9E9,9E9,9E9]];
    ! TCP 50 mm sobre la base del cilindro
    CONST robtarget pCil:=[[0,0,50],[0,0,1,0],[0,0,0,0],[9E9,9E9,9E9,9E9,9E9,9E9]];
    CONST robtarget pCama:=[[0,0,50],[0,0,1,0],[0,0,0,0],[9E9,9E9,9E9,9E9,9E9,9E9]];
    CONST robtarget pA1:=[[0,0,50],[0,0,1,0],[0,0,0,0],[9E9,9E9,9E9,9E9,9E9,9E9]];
    ! Puerta: el costado del gripper empuja la manija (sirve con o sin pieza en la mano)
    CONST robtarget pPuerta:=[[-42.5,0,-80],[0,0,1,0],[0,0,0,0],[9E9,9E9,9E9,9E9,9E9,9E9]];

    !--- Parametros y estado (se conectaran a la interfaz de ScreenMaker)
    PERS num nTiempoMec:=180;       ! Tiempo de fresado [s], editable desde la HMI (Mecanizado [s])
    PERS num nPosBandeja:=0;        ! Siguiente posicion de la bandeja (0=A1 ... 5=B3)
    PERS num nPiezas:=0;            ! Piezas terminadas
    PERS num nBandejas:=0;          ! Bandejas completadas
    PERS num nCiclo:=0;             ! Tiempo del ultimo ciclo [s]
    PERS bool bPuertaAbierta:=FALSE;

    !--- Variables de la interfaz (ScreenMaker)
    PERS bool bMarcha:=FALSE;       ! TRUE = ciclo en marcha (boton Iniciar / Detener)
    PERS bool bPausa:=FALSE;        ! TRUE = ciclo en pausa (boton Pausar)
    PERS bool bIrHome:=FALSE;       ! Peticion de ir a Home (boton Ir a Home)
    PERS bool bReiniciar:=FALSE;    ! Peticion de reiniciar contadores
    PERS string sEstado:="DETENIDO";
    PERS string sSiguiente:="A1";   ! Siguiente posicion libre de la bandeja
    PERS num nRestante:=0;          ! Segundos que faltan de mecanizado
    PERS bool bMecanizando:=FALSE;
    PERS bool bPiezaEnCNC:=FALSE;
    PERS bool bA1:=FALSE;
    PERS bool bA2:=FALSE;
    PERS bool bA3:=FALSE;
    PERS bool bB1:=FALSE;
    PERS bool bB2:=FALSE;
    PERS bool bB3:=FALSE;

    CONST num nPaso:=100;           ! Distancia entre posiciones de la bandeja [mm]
    CONST num nRecorrido:=480;      ! Recorrido de la puerta [mm]
    VAR num nFila:=0;
    VAR num nCol:=0;
    VAR clock reloj;
    VAR clock relojMec;

    !--- Panel HMI en el FlexPendant
    VAR string sLin{7};
    CONST string sBotones{5}:=["Iniciar","Pausar","Detener","Ir a Home","Tiempo"];

    !=====================================================================
    PROC main()
        rInicializar;
        WHILE TRUE DO
            ! Atiende los botones de la interfaz
            IF bReiniciar THEN
                nPiezas:=0;
                nBandejas:=0;
                bReiniciar:=FALSE;
            ENDIF
            IF bIrHome THEN
                sEstado:="HOME";
                MoveAbsJ jHome,v500,fine,tGripper;
                bIrHome:=FALSE;
            ENDIF
            IF bMarcha THEN
                rCiclo;
                ! Al terminar cada pieza el panel queda 2 s para atender botones
                rPanel\nMax:=2;
            ELSE
                sEstado:="DETENIDO";
                ! Detenido: el panel espera hasta que se pulse un boton
                rPanel;
            ENDIF
        ENDWHILE
    ENDPROC

    !---------------------------------------------------------------------
    ! Detiene el robot entre etapas mientras la interfaz pida pausa
    PROC rPausa()
        WHILE bPausa DO
            sEstado:="PAUSA";
            rPanel;
        ENDWHILE
        IF bMarcha THEN
            sEstado:="RUN";
        ELSE
            sEstado:="PARANDO";
        ENDIF
    ENDPROC

    !---------------------------------------------------------------------
    ! Actualiza los indicadores de la bandeja en la interfaz
    PROC rActualizarBandeja()
        bA1:=nPosBandeja>=1;
        bA2:=nPosBandeja>=2;
        bA3:=nPosBandeja>=3;
        bB1:=nPosBandeja>=4;
        bB2:=nPosBandeja>=5;
        bB3:=nPosBandeja>=6;
        TEST nPosBandeja
        CASE 0: sSiguiente:="A1";
        CASE 1: sSiguiente:="A2";
        CASE 2: sSiguiente:="A3";
        CASE 3: sSiguiente:="B1";
        CASE 4: sSiguiente:="B2";
        CASE 5: sSiguiente:="B3";
        DEFAULT: sSiguiente:="--";
        ENDTEST
    ENDPROC

    !---------------------------------------------------------------------
    ! Deja la celda lista: gripper abierto, robot en Home,
    ! una bandeja vacia en posicion y un cilindro en camino
    PROC rInicializar()
        ConfJ\Off;
        ConfL\Off;
        nPosBandeja:=0;
        bMarcha:=FALSE;
        bPausa:=FALSE;
        bMecanizando:=FALSE;
        nRestante:=0;
        rActualizarBandeja;
        SetDO doGripper,0;
        SetDO doPuerta,0;
        MoveAbsJ jHome,v1000,fine,tGripper;
        ! Al iniciar la simulacion no hay piezas: siempre se pide una bandeja y un cilindro
        ! (los sensores pueden conservar el valor de una corrida anterior)
        PulseDO\PLength:=0.2,doGenerarBandeja;
        WaitTime 1;
        WaitDI diBandejaEnPos,1;
        PulseDO\PLength:=0.2,doGenerarCil;
    ENDPROC

    !---------------------------------------------------------------------
    ! Un ciclo completo para una pieza
    PROC rCiclo()
        ClkReset reloj;
        ClkStart reloj;
        sEstado:="RUN";
        rPausa;
        rTomarCilindro;
        rPausa;
        rAbrirPuerta;
        rDejarEnCNC;
        bPiezaEnCNC:=TRUE;
        rCerrarPuerta;
        MoveAbsJ jHome,v1000,fine,tGripper;
        ! Mecanizado simulado: cuenta regresiva visible en la interfaz
        sEstado:="WAIT";
        bMecanizando:=TRUE;
        nRestante:=nTiempoMec;
        ClkReset relojMec;
        ClkStart relojMec;
        WHILE ClkRead(relojMec)<nTiempoMec DO
            nRestante:=nTiempoMec-Trunc(ClkRead(relojMec));
            ! El panel se refresca cada segundo y permite pausar
            rPanel\nMax:=1;
            IF bPausa THEN
                ClkStop relojMec;
                rPausa;
                sEstado:="WAIT";
                ClkStart relojMec;
            ENDIF
        ENDWHILE
        ClkStop relojMec;
        nRestante:=0;
        bMecanizando:=FALSE;
        sEstado:="RUN";
        rPausa;
        rAbrirPuerta;
        rTomarDeCNC;
        bPiezaEnCNC:=FALSE;
        rCerrarPuerta;
        rPausa;
        rDejarEnBandeja;
        MoveAbsJ jHome,v1000,fine,tGripper;
        ClkStop reloj;
        nCiclo:=ClkRead(reloj);
        nPiezas:=nPiezas+1;
        ! TPWrite "Pieza terminada: "\Num:=nPiezas;
        ! TPWrite "Tiempo de ciclo [s]: "\Num:=nCiclo;
    ENDPROC

    !---------------------------------------------------------------------
    ! Toma el cilindro detenido al final de la banda de material
    PROC rTomarCilindro()
        MoveAbsJ jHome,v1000,fine,tGripper;
        WaitDI diCilEnPos,1;
        MoveJ Offs(pCil,0,0,150),v1000,z50,tGripper\WObj:=wobjBandaMat;
        MoveL pCil,v100,fine,tGripper\WObj:=wobjBandaMat;
        SetDO doGripper,1;
        WaitTime 0.3;
        MoveL Offs(pCil,0,0,150),v200,z20,tGripper\WObj:=wobjBandaMat;
        ! Se pide el siguiente cilindro: llega mientras la CNC trabaja
        PulseDO\PLength:=0.2,doGenerarCil;
    ENDPROC

    !---------------------------------------------------------------------
    ! Abre la puerta empujando la manija hacia +Y
    ! (MoveL lento, orientacion constante y zona fine en los extremos)
    PROC rAbrirPuerta()
        IF bPuertaAbierta RETURN;
        MoveAbsJ jHome,v1000,z100,tGripper;
        MoveJ Offs(pPuerta,-150,-50,0),v1000,z50,tGripper\WObj:=wobjPuerta;
        MoveL Offs(pPuerta,0,-50,0),v100,fine,tGripper\WObj:=wobjPuerta;
        SetDO doPuerta,1;
        WaitTime 0.2;
        MoveL Offs(pPuerta,0,nRecorrido-50,0),v100,fine,tGripper\WObj:=wobjPuerta;
        SetDO doPuerta,0;
        WaitTime 0.2;
        MoveL Offs(pPuerta,-150,nRecorrido-50,0),v200,z20,tGripper\WObj:=wobjPuerta;
        bPuertaAbierta:=TRUE;
    ENDPROC

    !---------------------------------------------------------------------
    ! Cierra la puerta empujando la manija hacia -Y
    PROC rCerrarPuerta()
        IF NOT bPuertaAbierta RETURN;
        MoveAbsJ jHome,v1000,z100,tGripper;
        MoveJ Offs(pPuerta,-150,nRecorrido+50,0),v1000,z50,tGripper\WObj:=wobjPuerta;
        MoveL Offs(pPuerta,0,nRecorrido+50,0),v100,fine,tGripper\WObj:=wobjPuerta;
        SetDO doPuerta,1;
        WaitTime 0.2;
        MoveL Offs(pPuerta,0,50,0),v100,fine,tGripper\WObj:=wobjPuerta;
        SetDO doPuerta,0;
        WaitTime 0.2;
        MoveL Offs(pPuerta,-150,50,0),v200,fine,tGripper\WObj:=wobjPuerta;
        bPuertaAbierta:=FALSE;
    ENDPROC

    !---------------------------------------------------------------------
    ! Entra por la abertura y deja el cilindro sobre la cama
    PROC rDejarEnCNC()
        MoveAbsJ jHome,v1000,z100,tGripper;
        MoveJ Offs(pCama,-450,0,110),v1000,z50,tGripper\WObj:=wobjCNC;
        MoveL Offs(pCama,0,0,110),v200,z10,tGripper\WObj:=wobjCNC;
        MoveL pCama,v100,fine,tGripper\WObj:=wobjCNC;
        SetDO doGripper,0;
        WaitTime 0.3;
        MoveL Offs(pCama,0,0,110),v200,z10,tGripper\WObj:=wobjCNC;
        MoveL Offs(pCama,-450,0,110),v500,z50,tGripper\WObj:=wobjCNC;
    ENDPROC

    !---------------------------------------------------------------------
    ! Entra por la abertura y retira la pieza mecanizada
    PROC rTomarDeCNC()
        MoveAbsJ jHome,v1000,z100,tGripper;
        MoveJ Offs(pCama,-450,0,110),v1000,z50,tGripper\WObj:=wobjCNC;
        MoveL Offs(pCama,0,0,110),v200,z10,tGripper\WObj:=wobjCNC;
        MoveL pCama,v100,fine,tGripper\WObj:=wobjCNC;
        SetDO doGripper,1;
        WaitTime 0.3;
        MoveL Offs(pCama,0,0,110),v200,z10,tGripper\WObj:=wobjCNC;
        MoveL Offs(pCama,-450,0,110),v500,z50,tGripper\WObj:=wobjCNC;
    ENDPROC

    !---------------------------------------------------------------------
    ! Deja la pieza en la siguiente posicion libre (A1..A3, B1..B3)
    ! calculada con Offs a partir de A1
    PROC rDejarEnBandeja()
        WaitDI diBandejaEnPos,1;
        nFila:=nPosBandeja DIV 3;
        nCol:=nPosBandeja MOD 3;
        MoveAbsJ jHome,v1000,z100,tGripper;
        MoveJ Offs(pA1,-nPaso*nFila,nPaso*nCol,150),v1000,z50,tGripper\WObj:=wobjBandeja;
        MoveL Offs(pA1,-nPaso*nFila,nPaso*nCol,0),v100,fine,tGripper\WObj:=wobjBandeja;
        SetDO doGripper,0;
        WaitTime 0.3;
        MoveL Offs(pA1,-nPaso*nFila,nPaso*nCol,150),v200,fine,tGripper\WObj:=wobjBandeja;
        nPosBandeja:=nPosBandeja+1;
        rActualizarBandeja;
        IF nPosBandeja>=6 rCambiarBandeja;
    ENDPROC

    !---------------------------------------------------------------------
    ! Saca la bandeja llena y espera una vacia
    PROC rCambiarBandeja()
        PulseDO\PLength:=0.2,doSalirBandeja;
        WaitDI diBandejaEnPos,0;
        PulseDO\PLength:=0.2,doGenerarBandeja;
        WaitDI diBandejaEnPos,1;
        nPosBandeja:=0;
        nBandejas:=nBandejas+1;
        rActualizarBandeja;
    ENDPROC

    !=====================================================================
    ! HMI - La pantalla ScreenMaker escribe bMarcha/bPausa/bIrHome/nTiempoMec
    ! y lee el resto de variables PERS. rPanel solo cede tiempo a la tarea.
    !=====================================================================
    PROC rPanel(\num nMax)
        ! ScreenMaker atiende los botones mediante variables PERS.
        ! Esta espera evita el bloqueo de UIMessageBox del panel anterior.
        WaitTime 0.1;
    ENDPROC

    !---------------------------------------------------------------------
    ! Arma las lineas del panel con el estado actual de la celda
    PROC rLineasPanel()
        sLin{1}:="ESTADO: "+sEstado+"    Tiempo fresado: "+NumToStr(nTiempoMec,0)+" s";
        sLin{2}:="CNC  Puerta: "+fSiNo(bPuertaAbierta,"ABIERTA","CERRADA")
                 +"  Pieza: "+fSiNo(bPiezaEnCNC,"SI","NO");
        sLin{3}:="     Mecanizando: "+fSiNo(bMecanizando,"SI","NO")
                 +"   Restante: "+NumToStr(nRestante,0)+" s";
        sLin{4}:="BANDEJA A1"+fLed(bA1)+" A2"+fLed(bA2)+" A3"+fLed(bA3)
                 +"  B1"+fLed(bB1)+" B2"+fLed(bB2)+" B3"+fLed(bB3)+"  Sig: "+sSiguiente;
        sLin{5}:="Piezas: "+NumToStr(nPiezas,0)+"   Bandejas: "+NumToStr(nBandejas,0)
                 +"   Ultimo ciclo: "+NumToStr(nCiclo,1)+" s";
        sLin{6}:="Senales  diCil="+NumToStr(DInput(diCilEnPos),0)
                 +" diBand="+NumToStr(DInput(diBandejaEnPos),0)
                 +" doGrip="+NumToStr(DOutput(doGripper),0)
                 +" doPuerta="+NumToStr(DOutput(doPuerta),0);
        sLin{7}:="Pausar/Detener se atienden en la siguiente etapa segura";
    ENDPROC

    FUNC string fLed(bool b)
        IF b RETURN "[X]";
        RETURN "[ ]";
    ENDFUNC

    FUNC string fSiNo(bool b,string sSi,string sNo)
        IF b RETURN sSi;
        RETURN sNo;
    ENDFUNC

ENDMODULE
