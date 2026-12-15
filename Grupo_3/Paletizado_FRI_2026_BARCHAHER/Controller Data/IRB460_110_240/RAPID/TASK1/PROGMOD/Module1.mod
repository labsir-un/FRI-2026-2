MODULE Module1
    CONST robtarget Target_10:=[[1505,0,1376],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Target_20:=[[1505,0,1376],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Pack_Approach:=[[340,578.013,-500],[0.707106781,0,0,0.707106781],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST robtarget Pack1_Approach:=[[-833,300,-412],[0.707106781,0,0,0.707106781],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    CONST num PacksPerLayer := 5;
    CONST num PackHeight := 200;
    CONST num ReleaseOffset := 150;
    VAR num TotalLayers := 1;
    CONST num MinTransportHeight := 1600;
    CONST num TransportClearance := 500;
    CONST num PickupHeight := 800;
    CONST num FirstPackHeight := 612;
    VAR num CompletedPallets := 0;
    VAR num TransportHeight;
    VAR num PickupOffset;
    VAR num PalletOffset;
    VAR num CurrentLayer := 1;
    VAR num CurrentPack := 0;
    CONST num PackOffsetX{5} := [20,-400,-820,-120,-760];
    CONST num PackOffsetY{5} := [-20,-20,-20,480,480];
    VAR robtarget PackPosition;
    CONST robtarget HomeOff:=[[1505,-100,2176],[0,0,1,0],[0,0,0,0],[9E+09,9E+09,9E+09,9E+09,9E+09,9E+09]];
    
    
    PROC main()
       Home;
       CompletedPallets := 0;

    WHILE TRUE DO
        WaitDI PalletIn, 1;
        CurrentLayer := 1;
        CurrentPack := 0;
        WHILE CurrentLayer <= TotalLayers DO
            WHILE CurrentPack < PacksPerLayer DO
                WaitDI LocalStart, 1;
                CalculateHeights;
                Pack_Picking;
                Palletizing;
                CurrentPack := CurrentPack + 1;
            ENDWHILE
            CurrentPack := 0;
            CurrentLayer := CurrentLayer + 1;
        ENDWHILE
        Home;
        PulseDO \PLength:=0.3, NextPallet;
        WaitDI PalletIn, 0;
        CompletedPallets := CompletedPallets + 1;
    ENDWHILE

    ENDPROC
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
        SearchL \Stop,DI_GripperSensor,pDeteccion,Approach_Limit,v300,
        Gripper\WObj:=Conveyor_Bultos;
        MoveL Pack_Approach,v300,fine,Gripper\WObj:=Conveyor_Bultos;
        MoveL Offs(Pack_Approach,0,0,-PickupOffset),v1000,fine,Gripper\WObj:=Conveyor_Bultos;
        PulseDO PackPicked;
    ENDPROC
    PROC Palletizing()
        PackPosition := GetPackPosition(CurrentLayer,CurrentPack + 1);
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

    LayerHeight := FirstPackHeight + (CurrentLayer - 1) * PackHeight;
    TransportHeight := LayerHeight + TransportClearance;
    IF TransportHeight < MinTransportHeight THEN
        TransportHeight := MinTransportHeight;
    ENDIF
    PickupOffset := TransportHeight - PickupHeight;
    PalletOffset := TransportHeight - LayerHeight;

ENDPROC
ENDMODULE