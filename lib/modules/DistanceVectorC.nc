#include "../../includes/am_types.h"

configuration DistanceVectorC {
    provides interface DistanceVector;
}

implementation {
    components DistanceVectorP;
    DistanceVector = DistanceVectorP.DistanceVector;

    components new AMReceiverC(AM_DV) as DVReceive;
    DistanceVectorP.Receive -> DVReceive;
    
    components new SimpleSendC(AM_DV) as DVSender;
    DistanceVectorP.Sender -> DVSender;

    components ActiveMessageC;
    DistanceVectorP.AMPacket -> ActiveMessageC;

    // components NDiscoveryC;
    // DistanceVectorP.NeighborTable -> NDiscoveryC.NeighborTable;

    components new TimerMilliC() as updateTimer;
    //components new TimerMilliC() as sendTimer;
    components new TimerMilliC() as maintTimer;
    components new TimerMilliC() as triggerTimer;
    components new TimerMilliC() as distanceVectorTimer;
    components new TimerMilliC() as delayTimer;
    components new TimerMilliC() as fTableTimer;
    
    DistanceVectorP.updateTimer -> updateTimer;
    //DistanceVectorP.sendTimer -> sendTimer;
    DistanceVectorP.maintTimer -> maintTimer;
    DistanceVectorP.triggerTimer -> triggerTimer;
    DistanceVectorP.distanceVectorTimer -> distanceVectorTimer;
    DistanceVectorP.delayTimer -> delayTimer;
    DistanceVectorP.fTableTimer -> fTableTimer;

    components RandomC as Random;
    DistanceVectorP.Random -> Random;

    components TCPC;
    DistanceVectorP.TCP -> TCPC.TCP;
}