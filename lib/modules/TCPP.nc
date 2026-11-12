#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module TCPP {
    provides interface TCP;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface DistanceVector;
    uses interface AMPacket;
    uses interface NeighborTable;

    uses interface Timer<TMilli> as updateTimer;
    uses interface Timer<TMilli> as sendTimer;
    uses interface Timer<TMilli> as maintTimer;
    uses interface Timer<TMilli> as triggerTimer;
    uses interface Timer<TMilli> as distanceVectorTimer;
    uses interface Timer<TMilli> as delayTimer;
    uses interface Timer<TMilli> as fTableTimer;

    uses interface Timer<TMilli> as slidingWindowInTimer;
    uses interface Timer<TMilli> as slidingWindowOutTimer;

    uses interface Random;
}

implementation {

    //Need to add more variables here to account for sliding window
    typedef struct {
        uint16_t address;
        uint8_t sequenceNumber;
        uint8_t wrapAround;
        uint8_t sequenceNumberReceived;
        uint8_t wrapAroundReceived;

        //Need variables like these for each direction
        uint8_t outOldestUnAckByte;
        uint8_t outUnsentByte;
        uint8_t outQueuedByte;
        uint8_t outRetainedByte;
        uint8_t outSenderLimit;
        uint8_t outPeerWindow;

        uint8_t inOldestUnAckByte;
        uint8_t inUnsentByte;
        uint8_t inQueuedByte;
        uint8_t inRetainedByte;
        uint8_t inSenderLimit;
        uint8_t inPeerWindow;
    } reachableAddresses;

    typedef struct {
        uint8_t sequenceNumberSecondLast;
        uint8_t sequenceNumberLast;
        uint8_t active;
    } slidingWindow;

    #define NODES 256 
    #define WINDOW 10

    location reachableAddresses[NODES];
    slidingWindowOut slidingWindow[WINDOW];
    slidingWindowIn slidingWindow[WINDOW];


    //These are called repeatedly, if they have the same sequence number, then it means that they have not sent out a packet
    event void slidingWindowInTimer.fired(){
        uint8_t i = 0;
        for(i = 0; i < WINDOW; i++){
            if(slidingWindowIn[i].sequenceNumberSecondLast == slidingWindowIn[i].sequenceNumberLast && slidingWindowIn[i].active == 1){
                //Need to call for a refire
            } else {
                slidingWindowIn[i].sequenceNumberSecondLast = slidingWindowIn[i].sequenceNumberLast;
            }
        }
    }

    event void slidingWindowOutTimer.fired(){
        uint8_t i = 0;
        for(i = 0; i < WINDOW; i++){
            if(slidingWindowOut[i].sequenceNumberSecondLast == slidingWindowOut[i].sequenceNumberLast && slidingWindowOut[i].active == 1){
                //Need to call for a refire
            } else {
                slidingWindowOut[i].sequenceNumberSecondLast = slidingWindowOut[i].sequenceNumberLast;
            }
        }
    }

    //Specifically to forward packets
    error_t forward(pack *p) {
        uint16_t nextHop = 0;
        uint8_t cost = 0;

        if(!call DistanceVector.getRoute(p->dest, &nextHop, &cost)){
            dbg(ROUTING_CHANNEL, "IP: DROP no route - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        if(call Sender.send(*p, nextHop) != SUCCESS){
            dbg(ROUTING_CHANNEL, "IP: DROP send queue full - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        
        dbg(ROUTING_CHANNEL, "Routing Packet - src: %hu, dest: %hu, seq: %hu, next hop: %hu, cost: %hhu\n", p->src, p->dest, p->seq, nextHop, cost);
        
        return SUCCESS;
    }

    //Send a packet
    command error_t TCP.send(uint16_t dest){
        // ************* Need a way to get flags to be attached to a packet
        
        

    }

    //Receive a packet
    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack p;
        if(len != sizeof(pack)){
            return msg;
        }
        memcpy(&p, payload, sizeof(pack));         

        if(p.dest == TOS_NODE_ID){
            //For if packet is designated for this part

            //Find spot in table
            uint8_t i = 0;
            uint8_t srcIndex = 0;
            for(i = 0; i < NODES; i++){
                if(p.src = location[i]){
                    srcIndex = i;
                    i = NODES;
                }
            }
            //SYN
            if(SYN){
                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                send(SYN ACK);
            } else if(SYN ACK){
                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                send(SYN ACK);
            } else if(ACK){

            } else if(FIN){
                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                send(FIN ACK);
            } else if(FIN ACK){
                slidingWindowInTimer.stop();
            }

        } 
        else if(p.TTL <= 1){
            dbg(ROUTING_CHANNEL, "TCP: DROP TTL expired - src: %hu, dest: %hu, seq: %hu\n", p.src, p.dest, p.seq);
        } 
        else {
            p.TTL = p.TTL - 1;  
            //Forward is temp for now, logic is still relatively the same ig                 
            forward(&p);
        }
        return msg;



        // if(len == sizeof(pack)){
        //     call DistanceVector.receivedTuple((pack*) payload);
        // }
        return msg;
    }
}