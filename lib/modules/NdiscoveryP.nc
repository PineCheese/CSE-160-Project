#include "../../includes/channels.h"

module NDiscoveryP {
    provides interface NDiscovery;

    uses interface Timer<TMilli> as neighborTimer;
    uses interface Random as Random;
}

implementation {
    command void NDiscovery.start() {
        
        call neighborTimer.startPeriodic(500 + (uint16_t) (call Random.rand16()%500));
    }

    event void neighborTimer.fired() {
        dbg(NEIGHBOR_CHANNEL, "neighbor discovery started!!\n");
    }

    command void NDiscovery.printNeighbors() {
        dbg(NEIGHBOR_CHANNEL, "print neighbor tables\n");

    }
}