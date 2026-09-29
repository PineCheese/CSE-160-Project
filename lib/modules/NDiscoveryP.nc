#include "../../includes/channels.h"

module NDiscoveryP {
    provides interface NDiscovery;

    uses interface Timer<TMilli> as neighborTimer;
    uses interface Random as Random;
    uses interface Receive;
    uses interface SimpleSend as Sender;
}

implementation {
    uint16_t sequenceNumber = 0;
    uint16_t possibleNeigbors = 64; // Value to account for TinyOS' non dynamic memory allocation feature
    uint16_t numberOfCurrentNeighbors = 0;
    typedef struct {
        uint16_t address;
        uint8_t successfulReturn;
        uint8_t totalAttemptReturn; // Both just increment constantly
        uint8_t successRate; // Intentionally declaring as an int rather than a float, will do calculation as (success * 100)/total = rate as that will return a value from 0-100 as integers rather than 0-1, which still can be interpretted as a rate
        uint8_t lastSeen; // For phase 1 of the project I am not doing the method shown in the Sep 28 lecture of having an alpha, instead will just do a simple last seen only to determine if a link is broken
        bool active; // Based on prior two variables
    } neighborArray;

    neighborArray listOfNeighbors[possibleNeighbors];

    command void NDiscovery.start() {
        
        call neighborTimer.startPeriodic(500 + (uint16_t) (call Random.rand16()%500));
    }

    event void neighborTimer.fired() {
        dbg(NEIGHBOR_CHANNEL, "neighbor discovery started!!\n");
    }

    command void NDiscovery.printNeighbors() {
        dbg(NEIGHBOR_CHANNEL, "print neighbor tables\n");

    }

    command void NDiscovery.loadTopology(){
        
    }

    //Reused from the Flood Module with a couple small changes/deletions
    command error_t NDiscovery.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        pack sendPackage;
        uint32_t key;

        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = 1;
        sendPackage.seq = sequenceNumber;
        sendPackage.protocol = protocol;
        memcpy(sendPackage.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        dbg(NEIGHBOR_CHANNEL, "Neighbor Discovery: originating seq %hhu -> dest %hhu\n", sequenceNumber, dest);
        sequenceNumber++;

        return call Sender.send(sendPackage, AM_BROADCAST_ADDR);
    }

    command void NDiscovery.updateNeighbor(uint16_t neighbor){
        uint32_t key = possibleNeighbors + 1;// Out of bounds intentionally
        for(uint16_t i = 0; i < possibleNeighbors; i++){
            if(listOfNeighbors[i].address == neighbor){
                key = listOfNeighbors[i].address;
                i = possibleNeighbors;
            }
        }
        if(key == possibleNeighbors + 1){
            listOfNeighbors[numberOfCurrentNeighbors].address = neighbor;
            listOfNeighbors[numberOfCurrentNeighbors].successfulReturn = 1;
            listOfNeighbors[numberOfCurrentNeighbors].totalAttemptReturn = 1;
            listOfNeighbors[numberOfCurrentNeighbors].successRate = 100;
            listOfNeighbors[numberOfCurrentNeighbors].lastSeen = 0;
            listOfNeighbors[numberOfCurrentNeighbors].active = true;

            numberOfCurrentNeighbors++;
        } else {
            //Note: Need to increment totalAttemptReturn somehow independently of successfulReturn
            listOfNeighbors[key].successfulReturn = 1 + listOfNeighbors[key].successfulReturn;
            listOfNeighbors[key].totalAttemptReturn = 1 + listOfNeighbors[key].totalAttemptReturn;
            listOfNeighbors[key].successRate = (listOfNeighbors[key].successfulReturn * 100) / listOfNeighbors[key].totalAttemptReturn;
            listOfNeighbors[key].lastSeen = 0;
            listOfNeighbors[key].active = true;
        }
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack* myMsg;

        // if (len != sizeof(pack)) {
        //     dbg(GENERAL_CHANNEL, "Unknown Packet Type %d\n", len);
        //     return msg;
        // }

        myMsg = (pack*) payload;

        if (myMsg -> protocol == PROTOCOL_PING || myMsg -> protocol == PROTOCOL_PINGREPLY) {
            // uint32_t key = makeSeenKey(myMsg -> src, myMsg -> seq);
            // if (call SeenPackets.contains(key)) {
            //     dbg(FLOODING_CHANNEL, "Flooding: dropping duplicate seq %hhu from %hhu\n", myMsg -> seq, myMsg -> src);
            //     return msg;
            // }
            // call SeenPackets.insert(key, 1);

            dbg(NEIGHBOR_CHANNEL, "Neighbor: received seq %hhu from %hhu at %hhu (TTL %hhu)\n", myMsg -> seq, myMsg -> src, TOS_NODE_ID, myMsg -> TTL);

            //I dont think this is needed but gonna leave here for now
            // if (myMsg -> dest == TOS_NODE_ID || myMsg -> dest == AM_BROADCAST_ADDR) {
            //     signal Flood.receive(myMsg);
            // }
            signal NDiscovery.receive(myMsg);

            // if (myMsg -> dest != TOS_NODE_ID && myMsg -> dest != AM_BROADCAST_ADDR) {
            //     if (myMsg -> TTL > 0) {
            //         pack forwardPackage = *myMsg;
            //         forwardPackage.TTL = myMsg -> TTL - 1;
            //         dbg(FLOODING_CHANNEL, "Flooding: forwarding seq %hhu from %hhu, new TTL %hhu\n", myMsg -> seq, myMsg -> src, forwardPackage.TTL);
            //         call Sender.send(forwardPackage, AM_BROADCAST_ADDR);
            //     } 
            //     else {
            //         dbg(FLOODING_CHANNEL, "Flooding: TTL expired for seq %hhu from %hhu, dropping\n", myMsg -> seq, myMsg -> src);
            //     }
            // }
        return msg;
        }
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