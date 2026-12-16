MODULE Sellado
    !***********************************************************************
    ! Reto 3 - Aplicacion de sellante a parabrisas  (IRB 4600-40/2.55)
    !
    ! Supuestos (ver Reto3_SmartComponents_HMI.md):
    !  - tVentosa ya existe en CalibData (TCP [0,0,200], 15 kg). No se redeclara.
    !  - Boquilla fija, punta en (1929.3, 0, 974.3) mm respecto a la base del
    !    robot, HORIZONTAL y apuntando hacia el robot (eje Z de la herramienta
    !    = -X del mundo). El cordon va en la cara concava (interior) del vidrio.
    !  - El robot toma el vidrio horizontal en la banda de entrada (ventosas
    !    hacia abajo, sobre la cara convexa), lo gira en el aire hasta dejarlo
    !    de pie con la cara concava mirando a la boquilla, sella, lo gira de
    !    nuevo y lo deja horizontal en la banda de salida. Los giros ocurren en
    !    los MoveJ de aproximacion (de Tomar a Sellar y de Sellar a Entregar).
    !  - Vidrio = casquete esferico: cara convexa R=2500, cara concava R=2497,
    !    1400 x 800 mm, espesor 3 mm (archivo parabrisas.stp).
    !  - Los puntos del cordon se CALCULAN con la geometria de la esfera
    !    (no se ensenan uno por uno).
    !
    ! Marco del vidrio (wobjVidrio): origen en el APICE de la cara convexa,
    ! X/Y como en el STEP, Z hacia arriba, centro de la esfera en Z = -2500.
    !***********************************************************************

    ! ---------------- Geometria del vidrio ----------------
    CONST num cRext := 2500;     ! radio de la cara convexa (mm)
    CONST num cRint := 2497;     ! radio de la cara concava (mm)
    CONST num cZc := -2500;      ! Z del centro de la esfera en el marco del vidrio
    CONST num cSemiX := 700;     ! medio largo (mm)
    CONST num cSemiY := 400;     ! medio ancho (mm)
    CONST num cInset := 12;      ! borde -> centro del cordon (mm)
    CONST num cStand := 4;       ! separacion punta de boquilla - vidrio (mm)
    CONST num cAlzado := 150;    ! retirada del vidrio tras sellar (mm)
    CONST num cAprox := 300;     ! altura de aproximacion en toma y entrega (mm)

    ! ---------------- Herramientas, carga y objetos de trabajo ----------------
    ! tVentosa NO se declara aqui: esta en el modulo CalibData.

    ! Boquilla fija (TCP estacionario): robhold = FALSE, marco en coordenadas del mundo.
    ! Eje Z de la herramienta = -X mundo (hacia el robot), eje X = -Y mundo, eje Y = +Z mundo.
    ! Con esta eleccion el lado largo del vidrio (X del vidrio) queda horizontal y el
    ! lado corto vertical cuando el vidrio esta de pie. Cuaternion [0.5,0.5,-0.5,-0.5].
    PERS tooldata tBoquilla := [FALSE,[[1929.3,0,974.3],[0.5,0.5,-0.5,-0.5]],[0.001,[0,0,0.001],[1,0,0,0],0,0,0]];

    ! TODO: TCP del cepillo integrado en la pinza (medir sobre el modelo)
    PERS tooldata tCepillo := [TRUE,[[260,-6.552,45.042],[1,0,0,0]],[15,[0,0,100],[1,0,0,0],0.5,0.5,0.8]];

    ! Vidrio de ~8.5 kg; centro de gravedad ~45 mm bajo el apice (respecto al TCP de tVentosa)
    PERS loaddata ldVidrio := [8.5,[0,0,45],[1,0,0,0],0,0,0];

    ! Objeto de trabajo sostenido por el robot: marco en el apice del vidrio.
    ! El apice coincide con el TCP de tVentosa (z=200); eje Z del vidrio = -Z de la herramienta
    ! (giro de 180 grados sobre X).
    PERS wobjdata wobjVidrio := [TRUE,TRUE,"",[[0,0,200],[0,1,0,0]],[[0,0,0],[1,0,0,0]]];

    ! TODO CALIBRAR: marco en el apice del vidrio cuando esta detenido en el sensor de tope
    ! (valores provisionales).
    PERS wobjdata wobjEntrada := [FALSE,TRUE,"",[[914.516,1963.865,562],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];

    ! TODO CALIBRAR: marco en el apice del vidrio al soltarlo en la banda de salida
    ! (apice ~136 mm sobre la superficie de la banda). Valores provisionales.
    PERS wobjdata wobjSalida := [FALSE,TRUE,"",[[915,-1850,600],[1,0,0,0]],[[0,0,0],[1,0,0,0]]];

    ! Toma/entrega: TCP en el apice, herramienta apuntando hacia abajo
    CONST robtarget pPick := [[0,0,0],[0,1,0,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget pPlace := [[0,0,0],[0,1,0,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! TODO ENSENAR: cepillo sobre la punta de la boquilla (wobj0, tool = tCepillo);
    ! el cepillo llega por el lado del robot (-X) y barre en Y.
    PERS robtarget pLimpia := [[1929.3,0,974.3],[0,1,0,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    CONST jointtarget jHome := [[0,0,0,0,90,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];

    ! ---------------- Interfaz HMI (variables PERS enlazadas en ScreenMaker) ----------------
    PERS bool bStart := TRUE;        ! Iniciar (queda en TRUE hasta Detener)
    PERS bool bPause := FALSE;        ! Pausar (alterna)
    PERS bool bHome := FALSE;         ! Ir a Home
    PERS bool bLimpiarYa := FALSE;    ! Limpiar ahora
    PERS bool bResetConteo := FALSE;  ! Reiniciar conteo
    PERS bool bEnHome := FALSE;
    PERS num nLimpiarCada := 5;       ! N parabrisas entre limpiezas
    PERS num nVelSello := 200;        ! mm/s (100 a 300)
    PERS num nEntrados := 2;          ! contados por el sensor de inicio
    PERS num nSellados := 49;
    PERS num nLimpiezas := 9;
    PERS num nDesdeLimpia := 2;
    PERS num nTramo := 4;             ! 0 a 4
    PERS num nTiempoCiclo := 53.413;       ! s
    PERS string sEstado := "TOMANDO";

    VAR speeddata vSello := [200,500,5000,1000];
    VAR clock ckCiclo;
    VAR intnum intEntra;

    ! ---------------- Interrupcion: contar vidrios que entran ----------------
    TRAP trapEntra
        nEntrados := nEntrados + 1;
    ENDTRAP

    ! ---------------- Programa principal ----------------
    PROC main()
        Inicializar;
        WHILE TRUE DO
            IF bResetConteo THEN
                nEntrados := 0;
                nSellados := 0;
                nLimpiezas := 0;
                nDesdeLimpia := 0;
                nTiempoCiclo := 0;
                bResetConteo := FALSE;
            ENDIF
            IF bHome THEN
                IrAHome;
            ENDIF
            IF bStart THEN
                IF DInput(di_VidrioListo) = 1 THEN
                    CicloVidrio;
                ELSEIF bLimpiarYa THEN
                    Limpiar;
                ELSE
                    sEstado := "ESPERANDO VIDRIO";
                ENDIF
            ELSE
                IF bLimpiarYa THEN
                    Limpiar;
                ENDIF
                sEstado := "DETENIDO";
            ENDIF
            WaitTime 0.05;
        ENDWHILE
    ENDPROC

    PROC Inicializar()
        ConfJ \Off;
        ConfL \Off;
        GripLoad load0;
        SetDO do_Ventosas, 0;
        SetDO do_Sellante, 0;
        SetDO do_Limpieza, 0;
        bPause := FALSE;
        bHome := FALSE;
        bLimpiarYa := FALSE;
        nTramo := 0;
        vSello := [200,500,5000,1000];
        IDelete intEntra;
        CONNECT intEntra WITH trapEntra;
        ISignalDI di_VidrioInicio, 1, intEntra;
        WaitTime 1;
    ENDPROC

    ! ---------------- Ciclo de un parabrisas ----------------
    PROC CicloVidrio()
        ClkReset ckCiclo;
        ClkStart ckCiclo;
        MoveAbsJ jHome \NoEOffs, v1000, z50, tVentosa;
        Tomar;
        CheckPausa;
        Sellar;
        CheckPausa;
        Entregar;
        nSellados := nSellados + 1;
        nDesdeLimpia := nDesdeLimpia + 1;
        ClkStop ckCiclo;
        nTiempoCiclo := ClkRead(ckCiclo);
        IF nDesdeLimpia >= nLimpiarCada THEN
            bLimpiarYa := TRUE;
        ENDIF
        IF bLimpiarYa THEN
            Limpiar;
        ENDIF
    ENDPROC

    ! La pausa se atiende entre etapas (no a mitad del cordon de sellante)
    PROC CheckPausa()
        VAR string sPrev;
        IF bPause THEN
            sPrev := sEstado;
            sEstado := "PAUSADO";
            WaitUntil bPause = FALSE;
            sEstado := sPrev;
        ENDIF
    ENDPROC

    PROC IrAHome()
        sEstado := "YENDO A HOME";
        MoveAbsJ jHome \NoEOffs, v1500, fine, tVentosa;
        bEnHome := TRUE;
        bHome := FALSE;
    ENDPROC

    ! ---------------- Toma del parabrisas ----------------
    PROC Tomar()
        sEstado := "TOMANDO";
        bEnHome := FALSE;
        MoveJ Offs(pPick,0,0,cAprox), v2000, z20, tVentosa \WObj:=wobjEntrada;
        MoveL Offs(pPick,0,0,40), v2000, fine, tVentosa \WObj:=wobjEntrada;
        WaitTime 1;
        MoveL pPick, v50, fine, tVentosa \WObj:=wobjEntrada;
        SetDO do_Ventosas, 1;
        WaitTime 0.3;
        GripLoad ldVidrio;
        MoveL Offs(pPick,0,0,cAprox), v200, z20, tVentosa \WObj:=wobjEntrada;
    ENDPROC

    ! ---------------- Sellado de la cara concava ----------------
    ! Ocho puntos sobre la cara concava, a cInset del borde (4 esquinas + 4 medios).
    ! Cada lado es un arco de circunferencia (plano x=cte o y=cte cortando la esfera),
    ! por eso se recorre con MoveC (3 puntos definen el arco exacto).
    ! El primer MoveJ de esta rutina gira el vidrio de horizontal a de pie.
    PROC Sellar()
        VAR robtarget pC1;
        VAR robtarget pM1;
        VAR robtarget pC2;
        VAR robtarget pM2;
        VAR robtarget pC3;
        VAR robtarget pM3;
        VAR robtarget pC4;
        VAR robtarget pM4;
        VAR num xE;
        VAR num yE;

        IF nVelSello < 100 THEN
            nVelSello := 100;
        ENDIF
        IF nVelSello > 300 THEN
            nVelSello := 300;
        ENDIF
        vSello.v_tcp := nVelSello;

        xE := cSemiX - cInset;
        yE := cSemiY - cInset;
        pC1 := TargetBorde(xE, -yE);
        pM1 := TargetBorde(xE, 0);
        pC2 := TargetBorde(xE, yE);
        pM2 := TargetBorde(0, yE);
        pC3 := TargetBorde(-xE, yE);
        pM3 := TargetBorde(-xE, 0);
        pC4 := TargetBorde(-xE, -yE);
        pM4 := TargetBorde(0, -yE);

        sEstado := "SELLANDO";
        nTramo := 0;
        MoveJ Offs(pC1,0,0,-cAlzado), v500, z20, tBoquilla \WObj:=wobjVidrio;
        MoveL pC1, v100, fine, tBoquilla \WObj:=wobjVidrio;
        SetDO do_Sellante, 1;
        nTramo := 1;
        MoveC pM1, pC2, vSello, z1, tBoquilla \WObj:=wobjVidrio;
        nTramo := 2;
        MoveC pM2, pC3, vSello, z1, tBoquilla \WObj:=wobjVidrio;
        nTramo := 3;
        MoveC pM3, pC4, vSello, z1, tBoquilla \WObj:=wobjVidrio;
        nTramo := 4;
        MoveC pM4, pC1, vSello, fine, tBoquilla \WObj:=wobjVidrio;
        SetDO do_Sellante, 0;
        MoveL Offs(pC1,0,0,-cAlzado), v200, z20, tBoquilla \WObj:=wobjVidrio;
    ENDPROC

    ! Punto de la cara concava en (x,y) del marco del vidrio, a cStand mm de ella
    ! (por el lado concavo), con la boquilla normal a la superficie.
    ! Orientacion: el eje Z de la herramienta coincide con la normal n de la esfera
    ! (del centro hacia afuera). Rotacion minima respecto al marco del vidrio.
    FUNC robtarget TargetBorde(num x, num y)
        VAR robtarget t;
        VAR num zz;
        VAR num nx;
        VAR num ny;
        VAR num nz;
        VAR num s;
        VAR num ch;
        VAR num sh;

        zz := Sqrt(cRint*cRint - x*x - y*y);
        nx := x / cRint;
        ny := y / cRint;
        nz := zz / cRint;
        s := Sqrt(nx*nx + ny*ny);

        t.trans := [x - cStand*nx, y - cStand*ny, cZc + zz - cStand*nz];
        IF s < 0.0001 THEN
            t.rot := [1,0,0,0];
        ELSE
            ch := Sqrt((1 + nz) / 2);
            sh := Sqrt((1 - nz) / 2);
            t.rot := [ch, -ny/s*sh, nx/s*sh, 0];
        ENDIF
        t.robconf := [0,0,0,0];
        t.extax := [9E+09,9E+09,9E+09,9E+09,9E+09,9E+09];
        RETURN t;
    ENDFUNC

    ! ---------------- Entrega en la banda de salida ----------------
    PROC Entregar()
        sEstado := "ENTREGANDO";
        WaitDI di_SalidaLibre, 1;
        ! Este MoveJ devuelve el vidrio a la posicion horizontal
        MoveJ Offs(pPlace,0,0,cAprox), v500, z20, tVentosa \WObj:=wobjSalida;
        MoveL Offs(pPlace,0,0,40), v200, z5, tVentosa \WObj:=wobjSalida;
        MoveL pPlace, v50, fine, tVentosa \WObj:=wobjSalida;
        SetDO do_Ventosas, 0;
        WaitTime 0.3;
        GripLoad load0;
        MoveL Offs(pPlace,0,0,cAprox), v200, z20, tVentosa \WObj:=wobjSalida;
    ENDPROC

    ! ---------------- Limpieza de la boquilla (pinza sin vidrio) ----------------
    PROC Limpiar()
        VAR num i;
        sEstado := "LIMPIANDO";
        bEnHome := FALSE;
        MoveAbsJ jHome \NoEOffs, v1000, z50, tVentosa;
        SetDO do_Limpieza, 1;
        MoveJ Offs(pLimpia,-150,0,0), v500, z20, tCepillo \WObj:=wobj0;
        MoveL Offs(pLimpia,-30,0,0), v200, fine, tCepillo \WObj:=wobj0;
        FOR i FROM 1 TO 3 DO
            MoveL Offs(pLimpia,0,15,0), v100, fine, tCepillo \WObj:=wobj0;
            MoveL Offs(pLimpia,0,-15,0), v100, fine, tCepillo \WObj:=wobj0;
        ENDFOR
        MoveL Offs(pLimpia,-150,0,0), v200, z20, tCepillo \WObj:=wobj0;
        SetDO do_Limpieza, 0;
        nLimpiezas := nLimpiezas + 1;
        nDesdeLimpia := 0;
        bLimpiarYa := FALSE;
    ENDPROC
ENDMODULE
