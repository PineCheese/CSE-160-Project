#include "../../includes/channels.h"

module NDiscoveryP {
    provides interface NDiscovery;
    // provides interface NeighborTable;

    uses interface Timer<TMilli> as neighborTimer;
    uses interface Random as Random;
    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface DistanceVector;
}

implementation {
    uint16_t sequenceNumber = 0;
    #define NEIGHBORS 64 // Value to account for TinyOS' non dynamic memory allocation feature
    uint16_t numberOfCurrentNeighbors = 0;
    typedef struct {
        uint16_t address;
        uint16_t successfulReturn;
        uint16_t totalAttemptReturn; // Both just increment constantly
        uint16_t successRate; // Intentionally declaring as an int rather than a float, will do calculation as (success * 100)/total = rate as that will return a value from 0-100 as integers rather than 0-1, which still can be interpretted as a rate
        uint16_t lastSeen; // For phase 1 of the project I am not doing the method shown in the Sep 28 lecture of having an alpha, instead will just do a simple last seen only to determine if a link is broken
        uint16_t successRateWithAlpha;
        uint16_t sequenceNumberDV;
        bool active; // Based on prior two variables
    } neighborArray;

    typedef nx_struct oneNeighbor{
        nx_uint16_t address;
    }oneNeighbor;
    oneNeighbor neighborDV[1];
    neighborArray listOfNeighbors[NEIGHBORS];

    // todo: Rewrite NDiscovery
    // command bool NeighborTable.isNeighbor(uint16_t addr) {
    //     uint8_t i;

    //     for (i = 0; i < numberOfCurrentNeighbors; i++) {
    //         if (listOfNeighbors[i].address == addr && listOfNeighbors[i].active) {
    //             return TRUE;
    //         }
    //     }
    //     return FALSE;
    // }

    // command uint8_t NeighborTable.getNeighbors(uint16_t *buf, uint8_t max) {
    //     uint8_t i;
    //     uint8_t count = 0;

    //     for (i = 0; i < numberOfCurrentNeighbors && count < max; i++) {
    //         if (listOfNeighbors[i].address != 0 && listOfNeighbors[i].active) {
    //             buf[count] = listOfNeighbors[i].address;
    //             count++;
    //         }
    //     }
    //     return count;
    // }

    command void NDiscovery.start() {
        
        call neighborTimer.startPeriodic(500 + (uint16_t) (call Random.rand16()%500));
    }

    event void neighborTimer.fired() {
        uint8_t i = 0;
        uint8_t payload[PACKET_MAX_PAYLOAD_SIZE];
        memset(payload, 0, PACKET_MAX_PAYLOAD_SIZE);
        
        for(i = 0; i < NEIGHBORS; i++){
            uint16_t addressCurrent = listOfNeighbors[i].address;
            //All neighbors printed
            if(addressCurrent == 0){
                // dbg(NEIGHBOR_CHANNEL, "All Neighbors Printed\n");
                i = NEIGHBORS;
                
            } else {
                // if(TOS_NODE_ID == 3){

                //     dbg(NEIGHBOR_CHANNEL, "%hhu is a neighbor with success rate: %hhu and last seen: %hhu successful return: %hhu total attempt: %hhu and alpha success rate: %hhu\n", addressCurrent, listOfNeighbors[i].successRate, listOfNeighbors[i].lastSeen, listOfNeighbors[i].successfulReturn, listOfNeighbors[i].totalAttemptReturn, listOfNeighbors[i].successRateWithAlpha);
                // }
                // uint8_t *payload;
                call NDiscovery.send(listOfNeighbors[i].address, PROTOCOL_NEIGHPING, payload);
                // dbg(NEIGHBOR_CHANNEL, "Called Neighbor %hhu from node %hhu\n", listOfNeighbors[i].address, TOS_NODE_ID);
            }
        }
        call NDiscovery.send(AM_BROADCAST_ADDR, PROTOCOL_NEIGHPING, payload);

        call NDiscovery.printNeighbors();
        // dbg(NEIGHBOR_CHANNEL, "neighbor discovery started!!\n");
    }

    //Should print neighbors based on the arrays which are filled
    command void NDiscovery.printNeighbors() {
        uint8_t i = 0;
        // dbg(NEIGHBOR_CHANNEL, "Printing neighbors of %hhu\n", TOS_NODE_ID);
        for(i = 0; i < NEIGHBORS; i++){
            uint16_t addressCurrent = listOfNeighbors[i].address;
            //All neighbors printed
            if(addressCurrent == 0){
                // dbg(NEIGHBOR_CHANNEL, "All Neighbors Printed\n");
                i = NEIGHBORS;
                
            } else {
                // if(TOS_NODE_ID == 3){

                //     dbg(NEIGHBOR_CHANNEL, "%hhu is a neighbor with success rate: %hhu with successful attempts: %hhu and total attempts: %hhu and last seen: %hhu and status: %hhu and alpha success: %hhu\n", addressCurrent, listOfNeighbors[i].successRate, listOfNeighbors[i].successfulReturn, listOfNeighbors[i].totalAttemptReturn, listOfNeighbors[i].lastSeen, listOfNeighbors[i].active, listOfNeighbors[i].successRateWithAlpha);
                // }
            }
        }

    }

    
    
    //Reused from the Flood Module with a couple small changes/deletions
    command error_t NDiscovery.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        pack sendPackageOuter;
        uint16_t key = NEIGHBORS + 1;// Out of bounds intentionally since unsigned int and cant do -1 instead as key
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(listOfNeighbors[i].address == dest){
                //key = listOfNeighbors[i].address;
                key = i;
                i = NEIGHBORS;
            }
        }
        //Only execute if the neighbor has already been discovered
        if(key != NEIGHBORS + 1 && protocol == PROTOCOL_NEIGHPING){
            // pack sendPackage;
            // dbg(NEIGHBOR_CHANNEL, "Success: %hhu Attempt: %hhu\n", listOfNeighbors[key].successfulReturn, listOfNeighbors[key].totalAttemptReturn);
            listOfNeighbors[key].lastSeen = listOfNeighbors[key].lastSeen + 1;
            listOfNeighbors[key].successRateWithAlpha = (listOfNeighbors[key].successRateWithAlpha * 0.9);
            listOfNeighbors[key].totalAttemptReturn = listOfNeighbors[key].totalAttemptReturn + 1;
            listOfNeighbors[key].successRate = (listOfNeighbors[key].successfulReturn * 100) / listOfNeighbors[key].totalAttemptReturn;
            //Last Seen being 1 is a temp only
            if(listOfNeighbors[key].successRateWithAlpha < 50 && listOfNeighbors[key].lastSeen > 4){
                if(listOfNeighbors[key].active == TRUE){
                    // pack sendPackage;
                    listOfNeighbors[key].active = FALSE;
                    // neighborDV[0].address = listOfNeighbors[key].address;
                    
                    // sendPackage.src = TOS_NODE_ID;
                    // sendPackage.dest = TOS_NODE_ID;
                    // sendPackage.TTL = 0;
                    // sendPackage.seq = listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV;
                    // listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV++;
                    // sendPackage.protocol = PROTOCOL_ROUTINGNEIGHBORDOWN;
                    // memcpy(sendPackage.payload, neighborDV, 2);
                
                    call DistanceVector.failedRoute(listOfNeighbors[key].address);
                }
                // dbg(NEIGHBOR_CHANNEL, "FALSE: successRateWithAlpha: %hhu, lastSeen: %hhu active: %hhu\n", listOfNeighbors[key].successRateWithAlpha, listOfNeighbors[key].lastSeen, listOfNeighbors[key].active );
            } else {
                // dbg(NEIGHBOR_CHANNEL, "TRUE: successRateWithAlpha: %hhu, lastSeen: %hhu\n", listOfNeighbors[key].successRateWithAlpha, listOfNeighbors[key].lastSeen );
                if(listOfNeighbors[key].active == FALSE){
                    // pack sendPackage;
                    listOfNeighbors[key].active = TRUE;
                    // neighborDV[0].address = listOfNeighbors[key].address;
                    
                    // sendPackage.src = TOS_NODE_ID;
                    // sendPackage.dest = TOS_NODE_ID;
                    // sendPackage.TTL = 0;
                    // sendPackage.seq = listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV;
                    // listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV++;
                    // sendPackage.protocol = PROTOCOL_ROUTINGNEIGHBORBACKUP;
                    // memcpy(sendPackage.payload, neighborDV, 2);
                
                    call DistanceVector.routeBackUp(listOfNeighbors[key].address);
                }
                
            }
        }
        sendPackageOuter.src = TOS_NODE_ID;
        sendPackageOuter.dest = dest;
        sendPackageOuter.TTL = 0;
        sendPackageOuter.seq = sequenceNumber;
        sendPackageOuter.protocol = protocol;
        memcpy(sendPackageOuter.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        // dbg(NEIGHBOR_CHANNEL, "Neighbor Discovery: originating seq %hhu -> dest %hhu\n", sequenceNumber, dest);
        sequenceNumber++;
        
        return call Sender.send(sendPackageOuter, AM_BROADCAST_ADDR);
    }
    
    command void NDiscovery.updateLastSeen(uint16_t neighbor){
        uint16_t key = NEIGHBORS + 1;// Out of bounds intentionally since unsigned int and cant do -1 instead as key
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(listOfNeighbors[i].address == neighbor){
                //key = listOfNeighbors[i].address;
                key = i;
                i = NEIGHBORS;
            }
        }
        //Only execute if the neighbor has already been discovered
        if(key != NEIGHBORS + 1){
            listOfNeighbors[key].lastSeen = listOfNeighbors[key].lastSeen + 1;
            listOfNeighbors[key].successRateWithAlpha = (listOfNeighbors[key].successRateWithAlpha * 0.9);
        }
    }

    command void NDiscovery.updateNeighbor(uint16_t neighbor, uint16_t numberInSequence){
        uint16_t key = NEIGHBORS + 1;// Out of bounds intentionally since unsigned int and cant do -1 instead as key
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(listOfNeighbors[i].address == neighbor){
                //key = listOfNeighbors[i].address;
                key = i;
                i = NEIGHBORS;
            }
        }
        //New neighbor
        if(key == NEIGHBORS + 1){
            pack sendPackage;
            listOfNeighbors[numberOfCurrentNeighbors].address = neighbor;
            listOfNeighbors[numberOfCurrentNeighbors].successfulReturn = 1;
            listOfNeighbors[numberOfCurrentNeighbors].totalAttemptReturn = 1;
            listOfNeighbors[numberOfCurrentNeighbors].successRate = 100;
            listOfNeighbors[numberOfCurrentNeighbors].successRateWithAlpha = 100;
            listOfNeighbors[numberOfCurrentNeighbors].lastSeen = 0;
            listOfNeighbors[numberOfCurrentNeighbors].active = TRUE;

            //Tell Distance Vector that it has a new neighbor, should send to itself basically
            // neighborDV[0].address = neighbor;
            
            // sendPackage.src = TOS_NODE_ID;
            // sendPackage.dest = TOS_NODE_ID;
            // sendPackage.TTL = 0;
            // sendPackage.seq = listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV;
            // listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV++;
            // sendPackage.protocol = PROTOCOL_ROUTINGNEIGHBOR;
            // memcpy(sendPackage.payload, neighborDV, 2);
        
            call DistanceVector.fillNeighbors(neighbor);
            // signal DistanceVector.receive(sendPackage);


            numberOfCurrentNeighbors++;
        } else {
            //Existing neighbor
            listOfNeighbors[key].successfulReturn = 1 + listOfNeighbors[key].successfulReturn;
            // if(listOfNeighbors[key].totalAttemptReturn == 0){

            //     listOfNeighbors[key].totalAttemptReturn = numberInSequence + 1;
            //     listOfNeighbors[key].successRate = 0;
            // } else {

            //     listOfNeighbors[key].successRate = (listOfNeighbors[key].successfulReturn * 100) / listOfNeighbors[key].totalAttemptReturn;
            // }
            listOfNeighbors[key].totalAttemptReturn = listOfNeighbors[key].totalAttemptReturn + 1;
            listOfNeighbors[key].successRate = (listOfNeighbors[key].successfulReturn * 100) / listOfNeighbors[key].totalAttemptReturn;
            listOfNeighbors[key].lastSeen = 0;
            listOfNeighbors[key].successRateWithAlpha = (listOfNeighbors[key].successRateWithAlpha * 0.9) + 10;
            // listOfNeighbors[key].active = TRUE;

            if(listOfNeighbors[key].successRateWithAlpha < 50 && listOfNeighbors[key].lastSeen > 4){
                if(listOfNeighbors[key].active == TRUE){

                    // pack sendPackage;
                    listOfNeighbors[key].active = FALSE;
                    // neighborDV[0].address = neighbor;
                    // sendPackage.src = TOS_NODE_ID;
                    // sendPackage.dest = TOS_NODE_ID;
                    // sendPackage.TTL = 0;
                    // sendPackage.seq = listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV;
                    // listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV++;
                    // sendPackage.protocol = PROTOCOL_ROUTINGNEIGHBORDOWN;
                    // memcpy(sendPackage.payload, neighborDV, 2);
                
                    // call Sender.send(sendPackage, AM_BROADCAST_ADDR);
                    call DistanceVector.failedRoute(listOfNeighbors[key].address);
                    // dbg(NEIGHBOR_CHANNEL, "FALSE: successRate: %hhu, lastSeen: %hhu active: %hhu\n", listOfNeighbors[key].successRate, listOfNeighbors[key].lastSeen, listOfNeighbors[key].active );
                }
            } else {
                // dbg(NEIGHBOR_CHANNEL, "TRUE: successRateWithAlpha: %hhu, lastSeen: %hhu\n", listOfNeighbors[key].successRateWithAlpha, listOfNeighbors[key].lastSeen );
                if(listOfNeighbors[key].active == FALSE){
                    // pack sendPackage;
                    listOfNeighbors[key].active = TRUE;
                    // neighborDV[0].address = neighbor;
                    // sendPackage.src = TOS_NODE_ID;
                    // sendPackage.dest = TOS_NODE_ID;
                    // sendPackage.TTL = 0;
                    // sendPackage.seq = listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV;
                    // listOfNeighbors[numberOfCurrentNeighbors].sequenceNumberDV++;
                    // sendPackage.protocol = PROTOCOL_ROUTINGNEIGHBORBACKUP;
                    // memcpy(sendPackage.payload, neighborDV, 2);
                
                    // call Sender.send(sendPackage, AM_BROADCAST_ADDR);

                    call DistanceVector.routeBackUp(listOfNeighbors[key].address);
                    // dbg(NEIGHBOR_CHANNEL, "TRUE: successRate: %hhu, lastSeen: %hhu active: %hhu\n", listOfNeighbors[key].successRate, listOfNeighbors[key].lastSeen, listOfNeighbors[key].active );
                }
                
            }
        }
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {

        
        pack* myMsg;

        myMsg = (pack*) payload;

        if (myMsg -> protocol == PROTOCOL_NEIGHPING || myMsg -> protocol == PROTOCOL_NEIGHPINGREPLY) {


            // dbg(NEIGHBOR_CHANNEL, "Neighbor: received seq %hhu from %hhu at %hhu (TTL %hhu)\n", myMsg -> seq, myMsg -> src, TOS_NODE_ID, myMsg -> TTL);

            //I dont think this is needed but gonna leave here for now
            // if (myMsg -> dest == TOS_NODE_ID || myMsg -> dest == AM_BROADCAST_ADDR) {
            //     signal Flood.receive(myMsg);
            // }
            signal NDiscovery.receive(myMsg);

        //return msg;
        }
    return msg;
    }

    //Fix compile time error
    event void DistanceVector.receive(pack *myMsg){
    }

}

/* From TestSim.py the load topology logic
    # Load a topo file and use it.
    def loadTopo(self, topoFile):
        print 'Creating Topo!'
        # Read topology file.
        topoFile = 'topo/'+topoFile
        f = open(topoFile, "r")
        self.numMote = int(f.readline());
        print 'Number of Motes', self.numMote
        for line in f:
            s = line.split()
            if s:
                print " ", s[0], " ", s[1], " ", s[2];
                self.r.add(int(s[0]), int(s[1]), float(s[2]))
                if not int(s[0]) in self.moteids:
                    self.moteids=self.moteids+[int(s[0])]
                if not int(s[1]) in self.moteids:
                    self.moteids=self.moteids+[int(s[1])]
*/