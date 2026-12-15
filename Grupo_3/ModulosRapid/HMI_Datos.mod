MODULE HMI_Datos
    ! ===== Variables compartidas entre la HMI (ScreenMaker) y el programa =====

    ! --- Órdenes desde la HMI (la HMI las pone en TRUE, RAPID las regresa a FALSE) ---
    PERS bool bHMI_Start := FALSE;
    PERS bool bHMI_Pausa := TRUE;
    PERS bool bHMI_Stop  := FALSE;
    PERS bool bHMI_Home  := FALSE;
    PERS bool bHMI_Reset := FALSE;

    ! --- Parámetro configurable desde la HMI ---
    PERS num N_capas := 2;

    ! --- Estado de la estiba (RAPID escribe, la HMI muestra) ---
    PERS num capa_actual   := 1;
    PERS num bulto_actual  := 0;
    PERS num bultos_estiba := 0;
    PERS num siguiente_pos := 1;
    PERS bool bCapaPar := FALSE;
    PERS bool bP1 := FALSE;
    PERS bool bP2 := FALSE;
    PERS bool bP3 := FALSE;
    PERS bool bP4 := FALSE;
    PERS bool bP5 := FALSE;

    ! --- Contadores y estado general ---
    PERS num bultos_total := 10;
    PERS num estibas      := 1;
    PERS num tiempo_ciclo := 14.1;
    PERS string estado    := "PAUSA";
ENDMODULE