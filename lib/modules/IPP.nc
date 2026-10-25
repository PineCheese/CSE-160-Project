#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module IPP {
    provides interface IP;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface DistanceVector;
}

implementation {
    // todo: route lookup, TTL rules, local delivery, forwarding.
    command error_t IP.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        dbg(ROUTING_CHANNEL, "IP: send to %hu (stub, dropped)\n", dest);
        return FAIL;
    }

    command error_t IP.sendWithTTL(uint16_t dest, uint8_t protocol, uint8_t ttl, uint8_t *payload) {
        dbg(ROUTING_CHANNEL, "IP: sendWithTTL to %hu (stub, dropped)\n", dest);
        return FAIL;
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        return msg;
    }
}