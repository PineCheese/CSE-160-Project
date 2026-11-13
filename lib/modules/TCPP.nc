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
        //Sequence number needs to count bytes, might need to just remove sequenceNumber and use one of the below variables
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
        uint8_t retryAttemptsRemaining;
        uint8_t active;
    } slidingWindow;


    //This is just a temp solution
    typedef struct {
        uint8_t byteOfData;
    } byteOfData;

    #define NODES 256 
    //Move to a higher number later as right now its stop and wait
    #define WINDOW 1
    #define PACKETBYTES 20

    location reachableAddresses[NODES];
    slidingWindowOut slidingWindow[WINDOW];
    slidingWindowIn slidingWindow[WINDOW]; // Only a variable which tracks outstanding bytes
    packetInfo byteOfData[PACKETBYTES];


    //These are called repeatedly, if they have the same sequence number, then it means that they have not sent out a packet
    //Commented out since I realized only the original sender should have a timer anyways
    // event void slidingWindowInTimer.fired(){
    //     uint8_t i = 0;
    //     for(i = 0; i < WINDOW; i++){
    //         if(slidingWindowIn[i].sequenceNumberSecondLast == slidingWindowIn[i].sequenceNumberLast && slidingWindowIn[i].active == 1 && slidingWindowIn[i].retryAttemptsRemaining > 0){
    //             //Need to call for a refire
    //             slidingWindowIn[i].retryAttemptsRemaining = slidingWindowIn[i].retryAttemptsRemaining - 1;
    //         } else {
    //             slidingWindowIn[i].sequenceNumberSecondLast = slidingWindowIn[i].sequenceNumberLast;
    //         }
    //     }
    // }

    event void slidingWindowOutTimer.fired(){
        uint8_t i = 0;
        for(i = 0; i < WINDOW; i++){
            if(slidingWindowOut[i].sequenceNumberSecondLast == slidingWindowOut[i].sequenceNumberLast && slidingWindowOut[i].active == 1 && slidingWindowOut[i].retryAttemptsRemaining > 0){
                //Need to call for a refire
                slidingWindowOut[i].retryAttemptsRemaining = slidingWindowOut[i].retryAttemptsRemaining - 1;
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
            dbg(ROUTING_CHANNEL, "TCP: DROP no route - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        if(call Sender.send(*p, nextHop) != SUCCESS){
            dbg(ROUTING_CHANNEL, "TCP: DROP send queue full - src: %hu, dest: %hu, seq: %hu\n", p->src, p->dest, p->seq);
            return FAIL;
        }
        
        dbg(ROUTING_CHANNEL, "Routing Packet - src: %hu, dest: %hu, seq: %hu, next hop: %hu, cost: %hhu\n", p->src, p->dest, p->seq, nextHop, cost);
        
        return SUCCESS;
    }

    //Get nodes which can be candidates for potentially having packets sent
    command void TCP.fillNeighbors(uint16_t node){
        uint16_t i = 0;
        for(i = 0; i < NODES; i++){
            if(location[i].address != 0){
                location[i].address = node;
                i = NODES;
            }
        }

    }

    //This is supposed to be the starting send function called by test cases in order to get the loop going
    command error_t TCP.startingSend(uint16_t dest){
        packetInfo[0] = 1;
        packetInfo[0] = 0;
        //Tell sliding window variable that a packet is out at the moment, we will have to keep track locally that the packet is supposed to be a SYN
        //even though it shouldnt be byte 1, this is effectively a temp solution for time being
        slidingWindowOut[0].sequenceNumberSecondLast = 0;
        slidingWindowOut[0].sequenceNumberLast = 1;
        slidingWindowOut[0].active = 1;
        slidingWindowOut[0].retryAttemptsRemaining = 3;
        //Start periodic callbacks
        slidingWindowOutTimer.startPeriodic(500);

        call TCP.send(dest, 15);
    }

    //Send a packet
    command error_t TCP.send(uint16_t dest, uint8_t TTL){
        
        pack sendPackage;
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = TTL;

        memcpy(sendPackage.payload, packetInfo, 20);
        //Assumes direct neighbor for now, need to change***
        call Sender.send(sendPackage, dest);
        
        

    }

    //Receive a packet
    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack p;
        uint8_t destination = 0;
        uint8_t i = 0;
        if(len != sizeof(pack)){
            return msg;
        }
        memcpy(&p, payload, sizeof(pack));         
        for(i = 0; i < NODES; i++){
            if(location[i] == p.src ){
                destination = i;
            }
        }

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
            //Null (0), SYN (1), ACK (2), FIN (3), Starting that the node is sending the data intially (4), Stating that the node is confirming the data was received and communicating back to the node (5)

            //If received SYN
            if(p[0] == 1 && p[1] == 0){
                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                packetInfo[0] = 1;
                packetInfo[1] = 2;

                // slidingWindowIn[0].sequenceNumberSecondLast = 0;
                // slidingWindowIn[0].sequenceNumberLast = 1;
                slidingWindowOut[0].active = 1;
                slidingWindowOut[0].retryAttemptsRemaining = 3;
                // slidingWindowInTimer.startPeriodic(500);

                call TCP.send(p.src, 15);
            //If received SYN ACK
            } else if(p[0] == 1 && p[1] == 0){
                uint8_t i = 0;
                uint8_t j = 0;
                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                packetInfo[0] = 2;
                packetInfo[1] = 4;

                //Got a response back so need to stop the timer and clear the fields, then restart timer again as we are properly sending information
                slidingWindowOutTimer.stop();
                slidingWindowOut[0].sequenceNumberSecondLast = 0;
                slidingWindowOut[0].sequenceNumberLast = 0;
                slidingWindowOut[0].active = 0;
                slidingWindowOut[0].retryAttemptsRemaining = 0;

                location[srcIndex].outOldestUnAckByte = 1;
                // Fill in the packets with numbers, then send the data
                for(i = 0; i < WINDOW; i++){
                    for(j = 2; j < PACKETBYTES; j++){
                        packetInfo[j] = (i * (PACKETBYTES - 2)) + j - 1;
                        location[srcIndex].outUnsentByte = packetInfo[j] + 1;
                    }
                    //Reminder its only the first byte of each message which is being saved
                    slidingWindowOut[i].sequenceNumberLast = (i * (PACKETBYTES - 2)) + 1;
                    slidingWindowOut[i].active = 1;
                    slidingWindowOut[i].retryAttemptsRemaining = 3;

                    
                    call TCP.send(p.dest, 15);

                }
                slidingWindowOutTimer.startPeriodic(500);

            // If received ACK, from initial sender
            } else if(p[0] == 2 && p[1] == 4){
                uint8_t i = 0;
                uint8_t j = 0;
                packetInfo[0] = 2;
                packetInfo[1] = 5;

                //Since received, just communicate back the information, worry about flow control later
                call TCP.send(p.src, 15);
            // If received ACK from the receiver
            } else if(p[0] == 2 && p[1] == 5){
                //Means successfully got back
                uint8_t startingByte = packetInfo[2];
                uint8_t index = 0;
                uint8_t i = 0;

                for(i = 0; i < WINDOW; i++ ){
                    if(slidingWindowOut[i].sequenceNumberLast == startingByte){
                        index = i;
                        i = NODES;
                    }
                }

                //Shift all nodes which come after it in the data forwards, and make sure to clean the data
                for(i = index; i < WINDOW - 1; i++){
                    slidingWindowOut[i].sequenceNumberSecondLast = slidingWindowOut[i + 1].sequenceNumberSecondLast;
                    slidingWindowOut[i].sequenceNumberLast = slidingWindowOut[i + 1].sequenceNumberLast;
                    slidingWindowOut[i].retryAttemptsRemaining = slidingWindowOut[i + 1].retryAttemptsRemaining;
                    slidingWindowOut[i].active = slidingWindowOut[i + 1].active;

                    slidingWindowOut[i + 1].sequenceNumberSecondLast = 0;
                    slidingWindowOut[i + 1].sequenceNumberLast = 0;
                    slidingWindowOut[i + 1].retryAttemptsRemaining = 0;
                    slidingWindowOut[i + 1].active = 0;
                }

                location[srcIndex].outOldestUnAckByte = slidingWindowOut[i].sequenceNumberLast; 
                for(i = 2; i < PACKETBYTES; i++){
                    packetInfo[j] = location[srcIndex].outUnsentByte + j - 1;
                }

                call TCP.send(p.src, 15);
            //If received FIN
            } else if(p[0] == 3){

                location[srcIndex].sequenceNumberReceived = location[srcIndex].sequenceNumberReceived + 1;
                packetInfo[0] = 3;
                packetInfo[1] = 2;
                send(p.src,15);
            //If received FIN ACK
            } else if(p[0] == 3 && p[1] == 2){
                // slidingWindowInTimer.stop();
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