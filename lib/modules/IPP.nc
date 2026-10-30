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
    // todo: route lookup, TTL rules, local delivery, forwarding
    uint16_t sequenceNumber = 0;

    // look up the route to p->dest and send p to the NEXT HOP only
    error_t forward(pack *p) {
        uint16_t nextHop = 0;
        uint8_t cost = 0;
        
        if(!call DistanceVector.getRoute(p->dest, &nextHop, &cost)){
            dbg(ROUTING_CHANNEL, "IP: DROP no route - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        dbg(ROUTING_CHANNEL, "IP: sending src %hu dest %hu with TTL %hhu\n", p->src, p->dest, p->TTL);
        if(call Sender.send(*p, nextHop) != SUCCESS){
            dbg(ROUTING_CHANNEL, "IP: DROP send queue full - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        
        dbg(ROUTING_CHANNEL, "Routing Packet - src: %hu, dest: %hu, seq: %hu, next hop: %hu, cost: %hhu\n", p->src, p->dest, p->seq, nextHop, cost);
        
        return SUCCESS;
    }

    command error_t IP.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        pack sendPackage;
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = MAX_TTL;                 //change was 0
        sendPackage.seq = sequenceNumber;
        sequenceNumber++;                         
        sendPackage.protocol = protocol;
        
        memcpy(sendPackage.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        if(dest == TOS_NODE_ID){                   //ping to myself
            signal IP.receive(&sendPackage);
            return SUCCESS;
        }
        return forward(&sendPackage);              // change was Sender.send(sendPackage, AM_BROADCAST_ADDR)
    }

    command error_t IP.sendWithTTL(uint16_t dest, uint8_t protocol, uint8_t ttl, uint8_t *payload) {
        pack sendPackage;
        if(ttl == 0){
            return FAIL;
        }
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = ttl;
        sendPackage.seq = sequenceNumber;
        sequenceNumber++;
        sendPackage.protocol = protocol;
        
        memcpy(sendPackage.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        if(dest == TOS_NODE_ID){
            signal IP.receive(&sendPackage);
            return SUCCESS;
        }
        return forward(&sendPackage);
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack p;
        if(len != sizeof(pack)){
            return msg;
        }
        memcpy(&p, payload, sizeof(pack));         //own copy, the receive buffer is given back

        if(p.dest == TOS_NODE_ID){
            if(p.TTL > 0){
                signal IP.receive(&p);
            } 
            else {
                dbg(ROUTING_CHANNEL, "IP: DROP TTL 0 at destination - src: %hu, dest: %hu, seq: %hu\n", p.src, p.dest, p.seq);
            }
        } 
        else if(p.TTL <= 1){
            dbg(ROUTING_CHANNEL, "IP: DROP TTL expired - src: %hu, dest: %hu, seq: %hu\n", p.src, p.dest, p.seq);
        } 
        else {
            p.TTL = p.TTL - 1;                     // decrement once, never reset
            forward(&p);
        }
        return msg;
    }

    event void DistanceVector.receive(pack *myMsg){
        //temp to fix compile errors
    }
}