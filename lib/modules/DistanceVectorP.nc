#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module DistanceVectorP {
    provides interface DistanceVector;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface AMPacket;
    uses interface NeighborTable;

    uses interface Timer<TMilli> as updateTimer;
    uses interface Timer<TMilli> as sendTimer;
    uses interface Timer<TMilli> as maintTimer;
    uses interface Timer<TMilli> as triggerTimer;
    uses interface Random;
}

implementation {
    // todo: routing table, advertisements, poison reverse, expiry.
    command void DistanceVector.start() {
        dbg(ROUTING_CHANNEL, "DV: start (stub)\n");
    }

    command bool DistanceVector.getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost) {
        return FALSE;
    }

    command void DistanceVector.printTable() {
        dbg(ROUTING_CHANNEL, "DV: routing table (stub)\n");
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        return msg;
    }

    event void NeighborTable.neighborUp(uint16_t addr) {}
    event void NeighborTable.neighborDown(uint16_t addr) {}

    event void updateTimer.fired() {}
    event void sendTimer.fired() {}
    event void maintTimer.fired() {}
    event void triggerTimer.fired() {}
}