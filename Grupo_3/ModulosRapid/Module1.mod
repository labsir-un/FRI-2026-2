MODULE Module1
 

    CONST robtarget Target_10:=[[1505,0,1376],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_20:=[[1505,0,1376],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Pack_Approach:=[[340,578.013,-500],[0.707106781,0,0,0.707106781],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Pack1_Approach:=[[-833,300,-412],[0.707106781,0,0,0.707106781],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST num PacksPerLayer := 5;
    CONST num PackHeight := 200;
    CONST num ReleaseOffset := 150;
    CONST num MinTransportHeight := 1600;
    CONST num TransportClearance := 500;
    CONST num PickupHeight := 800;
    CONST num FirstPackHeight := 612;
    VAR num TransportHeight;
    VAR num PickupOffset;
    VAR num PalletOffset;
    CONST num PackOffsetX{5} := [20,-400,-820,-120,-760];
    CONST num PackOffsetY{5} := [-20,-20,-20,480,480];
    VAR robtarget PackPosition;
    CONST robtarget HomeOff:=[[1505,-100,2176],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! HMI: reloj para el tiempo de ciclo e interrupcion del Paro
    VAR clock clkCiclo;
    VAR intnum intParo;
    VAR intnum intPausa;

   PROC main()

    PulseDO \PLength:=0.3, LocalReset;

    InicializarHMI;
    Home;

    EsperarInicio;

    PulseDO \PLength:=0.3, StartRoutine;

    WHILE TRUE DO
        IF bHMI_Reset THEN

            ResetProduccion;

        ELSEIF bHMI_Stop THEN
            RevisarPausaStop;

        ELSEIF PalletIn = 0 THEN

            estado := "ESPERA ESTIBA";
            WaitTime 0.1;

        ! ===== INICIALIZAR NUEVA ESTIBA =====
        ELSEIF capa_actual = 0 THEN

            capa_actual := 1;
            bulto_actual := 0;
            bultos_estiba := 0;
            siguiente_pos := 1;

            LimpiarCapaHMI;

        ! ===== ESTIBA COMPLETA =====
        ELSEIF capa_actual > N_capas THEN

            estado := "CAMBIO ESTIBA";

            Home;

            PulseDO \PLength:=0.3, NextPallet;
            WaitDI PalletIn, 0;

            estibas := estibas + 1;

            capa_actual := 0;
            bulto_actual := 0;
            bultos_estiba := 0;
            siguiente_pos := 1;

            LimpiarCapaHMI;
            bCapaPar := FALSE;

        ! ===== ESPERA DE BULTO =====
        ELSEIF LocalStart = 0 THEN

            estado := "ESPERA BULTO";
            WaitTime 0.1;

        ! ===== PROCESAR BULTO =====
        ELSE

            estado := "RUN";

            ClkReset clkCiclo;
            ClkStart clkCiclo;

            CalculateHeights;
            Pack_Picking;
            Palletizing;

            ClkStop clkCiclo;

            tiempo_ciclo := Round(ClkRead(clkCiclo)\Dec:=1);

            ActualizarHMI;

            bulto_actual := bulto_actual + 1;
            siguiente_pos := bulto_actual + 1;

            ! Cambio de capa
            IF bulto_actual >= PacksPerLayer THEN

                bulto_actual := 0;
                capa_actual := capa_actual + 1;
                siguiente_pos := 1;

                LimpiarCapaHMI;

            ENDIF

        ENDIF

    ENDWHILE

ENDPROC

    ! ---------------- Rutinas originales de Juan ----------------
    PROC Home()
        MoveJ HomeOff,v1000,z1,Gripper\WObj:=wobj0;
    ENDPROC

    PROC Pack_Picking()
        VAR robtarget pDeteccion;
        VAR robtarget Approach_Limit;
        SetDO PackPicked, 0;
        MoveL Offs(Pack_Approach,0,0,-PickupOffset),v1000,fine,Gripper\WObj:=Conveyor_Bultos;
        MoveL Pack_Approach,v500,fine,Gripper\WObj:=Conveyor_Bultos;
        Approach_Limit := Offs(Pack_Approach,0,0,400);
        SearchL \Stop,DI_GripperSensor,pDeteccion,Approach_Limit,v100,Gripper\WObj:=Conveyor_Bultos;
        MoveL Pack_Approach,v300,fine,Gripper\WObj:=Conveyor_Bultos;
        MoveL Offs(Pack_Approach,0,0,-PickupOffset),v1000,fine,Gripper\WObj:=Conveyor_Bultos;
        PulseDO PackPicked;
    ENDPROC

    PROC Palletizing()
        PackPosition := GetPackPosition(capa_actual,bulto_actual + 1);
        MoveL Offs(PackPosition,0,0,-PalletOffset),v1000,fine,Gripper\WObj:=Conveyor_Pallets;
        MoveL Offs(PackPosition,0,0,-300),v500,fine,Gripper\WObj:=Conveyor_Pallets;
        MoveL Offs(PackPosition,0,0,-ReleaseOffset),v300,fine,Gripper\WObj:=Conveyor_Pallets;
        PulseDO \PLength:=0.3, Pack_Release;
        WaitTime 0.5;
        MoveL Offs(PackPosition,0,0,-300),v300,fine,Gripper\WObj:=Conveyor_Pallets;
        MoveL Offs(PackPosition,0,0,-PalletOffset),v1000,fine,Gripper\WObj:=Conveyor_Pallets;
    ENDPROC

    FUNC robtarget GetPackPosition(num LayerIndex,num PackIndex)
        VAR num OffsetX;
        VAR num OffsetY;
        VAR num OffsetZ;
        VAR robtarget TargetPosition;

        OffsetX := PackOffsetX{PackIndex};
        OffsetY := PackOffsetY{PackIndex};
        OffsetZ := -(LayerIndex - 1) * PackHeight;
        IF (LayerIndex MOD 2) = 0 THEN
            OffsetY := 400 - OffsetY;
        ENDIF
        TargetPosition := Offs(Pack1_Approach,OffsetX,OffsetY, OffsetZ);
        IF PackIndex >= 4 THEN
            TargetPosition := RelTool(TargetPosition,0,0,0\Rz:=90);
        ENDIF
        RETURN TargetPosition;
    ENDFUNC

    PROC CalculateHeights()
        VAR num LayerHeight;
        LayerHeight := FirstPackHeight + (capa_actual - 1) * PackHeight;
        TransportHeight := LayerHeight + TransportClearance;
        IF TransportHeight < MinTransportHeight THEN
            TransportHeight := MinTransportHeight;
        ENDIF
        PickupOffset := TransportHeight - PickupHeight;
        PalletOffset := TransportHeight - LayerHeight;
    ENDPROC

    ! ---------------- Rutinas nuevas para la HMI ----------------

    ! Deja todo listo al arrancar y conecta la interrupcion del Paro
    PROC InicializarHMI()
        bHMI_Start := FALSE;
        bHMI_Pausa := FALSE;
        bHMI_Stop  := FALSE;
        bHMI_Home  := FALSE;
        bHMI_Reset := FALSE;
        capa_actual := 1;
        bulto_actual := 0;
        siguiente_pos := 1;
        LimpiarCapaHMI;
        IDelete intParo;
        CONNECT intParo WITH trParo;
        ISignalDO DO_HMI_Paro, 1, intParo;
        IDelete intPausa;
        CONNECT intPausa WITH trPausa;
        IPers bHMI_Pausa, intPausa;
        estado := "LISTO";
        
    ENDPROC

    ! Espera el boton Iniciar. Mientras tanto atiende Ir a Home y Reset conteo
   PROC EsperarInicio()

    WHILE NOT (bHMI_Start OR bHMI_Reset) DO

        IF bHMI_Home THEN
            bHMI_Home := FALSE;
            Home;
        ENDIF

        WaitTime 0.1;

    ENDWHILE

    bHMI_Start := FALSE;

    IF NOT bHMI_Reset THEN
        estado := "RUN";
    ENDIF

ENDPROC

    ! Punto seguro: se llama con el bulto ya soltado
PROC RevisarPausaStop()

    IF bHMI_Stop THEN
        bHMI_Stop := FALSE;
        bHMI_Start := FALSE;
        estado := "DETENIDO";
        Home;
        EsperarInicio;
    ENDIF

ENDPROC

    ! Actualiza lo que muestra la HMI despues de cada bulto
    PROC ActualizarHMI()
        TEST bulto_actual + 1
        CASE 1:
            bP1 := TRUE;
        CASE 2:
            bP2 := TRUE;
        CASE 3:
            bP3 := TRUE;
        CASE 4:
            bP4 := TRUE;
        CASE 5:
            bP5 := TRUE;
        ENDTEST
        bultos_estiba := bultos_estiba + 1;
        bultos_total := bultos_total + 1;
    ENDPROC

    ! Pone en gris las 5 posiciones e indica si la capa es par
    PROC LimpiarCapaHMI()
        bP1 := FALSE;
        bP2 := FALSE;
        bP3 := FALSE;
        bP4 := FALSE;
        bP5 := FALSE;
        bCapaPar := (capa_actual MOD 2 = 0);
    ENDPROC

    PROC ResetProduccion()

        estado := "RESET";

        Home;

        IF PalletIn = 1 THEN
            PulseDO \PLength:=0.3, NextPallet;
            WaitDI PalletIn, 0;
        ENDIF

        capa_actual := 0;
        bulto_actual := 0;
        bultos_estiba := 0;
        bultos_total := 0;
        estibas := 0;
        tiempo_ciclo := 0;
        siguiente_pos := 1;
        LimpiarCapaHMI;
        bCapaPar := FALSE;
        bHMI_Reset := FALSE;
        bHMI_Pausa := FALSE;
        estado := "ESPERA ESTIBA";
    ENDPROC
    TRAP trParo
        StopMove;
        estado := "PARO";
        Stop;                            ! el programa queda detenido
        StartMove;                       ! al reanudar (Play), el robot continua
        estado := "RUN";
    ENDTRAP
    TRAP trPausa

    VAR string estadoAnterior;

    IF bHMI_Pausa THEN

        estadoAnterior := estado;

        StopMove;

        bHMI_Start := FALSE;
        estado := "PAUSA";

        WaitUntil bHMI_Start;

        bHMI_Start := FALSE;
        bHMI_Pausa := FALSE;

        estado := estadoAnterior;

        StartMove;

    ENDIF

ENDTRAP
ENDMODULE
