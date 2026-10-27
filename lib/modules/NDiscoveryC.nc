#include "../../includes/packet.h"

configuration NDiscoveryC {
    provides interface NDiscovery;
    // provides interface NeighborTable;
}

implementation {
    components NDiscoveryP;
    NDiscovery = NDiscoveryP.NDiscovery;
    // NeighborTable = NDiscoveryP.NeighborTable;

    components new AMReceiverC(AM_PACK) as NDiscoveryReceive;
    NDiscoveryP.Receive -> NDiscoveryReceive;
    components new SimpleSendC(AM_PACK) as NDiscoverySender;
    NDiscoveryP.Sender -> NDiscoverySender;

    components new TimerMilliC() as neighborTimer;
    components RandomC as Random;

    components DistanceVectorC;
    NDiscoveryP.DistanceVector -> DistanceVectorC.DistanceVector;

    NDiscoveryP.neighborTimer -> neighborTimer;
    NDiscoveryP.Random -> Random;

}