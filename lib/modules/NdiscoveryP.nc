#include "../../includes/channels.h"

module NDiscoveryP {
    rovides interface NDiscovery;

    uses interface Random as Raandom;
    uses interface Timer<TMilli> as neighborTimer;
}

implementation {
    command void NDiscovery.start() {
        call neighborTimer.startPeriodic(500) + (unint8_t) (call Random)
    }

    event void neighborTimer.fired() {
        dbg.(NEIGHBOR_CHANNEL, "neighbor discovery start!/n");
    }

    command void NDiscovery.printNeighbors() {
        dbg.(NEIGHBOR_CHANNEL, "print neighbor table./n");3
    }
}