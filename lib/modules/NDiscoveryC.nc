#include "../../includes/packets.h"

configuration NDiscoveryC {
    provides interface NDiscovery;
}

implementation {
    components NDiscoveryP;
    NDiscovery = NDiscoveryP.NDiscovery;

    components new AMReceiverC(AM_PACK) as NDiscoveryReceive;
    NDiscoveryP.Receive -> NDiscoveryReceive;
    components new SimpleSendC(AM_PACK) as NDiscoverySender;
    NDiscoveryP.Sender -> NDiscoverySender;

    components new TimerMilliC() as neighborTimer;
    components RandomC as Random;

    NDiscoveryP.neighborTimer -> neighborTimer;
    NDiscoveryP.Random -> Random;

}