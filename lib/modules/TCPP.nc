#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module TCPP {
    provides interface TCP;

    uses interface IP;
    uses interface Timer<TMilli> as slidingWindowOutTimer;
    uses interface Timer<TMilli> as flowControlTimer;
}

implementation {

    // Keep constants in named definitions: header widths, maximum data length, connection-table
    // size, buffer capacities, sender window, retry interval, retry limit, and closing-state retention.
    #define NODES 8 // connection slots
    #define WINDOW 12 // data segments allowed outstanding: 1 = stop and wait. Raise it for sliding window.
    #define TRACKED (NODES * (WINDOW + 1)) // per connection: window data segments plus one control segment (SYN, SYN-ACK or FIN)
    #define BUFFER_SIZE 128
    #define TICK_MS 250              
    #define RTO_TICKS 15 // retransmission timeout
    #define MAX_RETRIES 5 // dead peer fails after about 12.5s
    #define TIME_WAIT_TICKS 60 // closing state kept 15 s, longer than the retry window
    #define ISN_CLIENT 100 // fixed initial sequence numbers, one per direction
    #define ISN_SERVER 300

    // return codes shared with SocketP (same values)
    #define SOCK_ERR_STATE -2
    #define SOCK_ERR_CONN_FAILED -5
    #define SOCK_WOULD_BLOCK -6
    #define SOCK_EOF -7

    // packet info layout (20 bytes = PACKET_MAX_PAYLOAD_SIZE)
    #define F_SRCPORT 0
    #define F_DESTPORT 1
    #define F_FLAGS 2
    #define F_SEQ 3                 
    #define F_ACK 5                  
    #define F_WINDOW 7              
    #define F_LEN 8                  
    #define F_DATA 9                 
    #define MAX_DATA (PACKET_MAX_PAYLOAD_SIZE - F_DATA) // 11 data bytes per segment

    // flags: SYN-ACK = SYN | ACK
    #define FLAG_SYN 0x01
    #define FLAG_ACK 0x02
    #define FLAG_FIN 0x04
    #define FLAG_DATA 0x08

    // states
    #define ST_CLOSED 0
    #define ST_LISTEN 1
    #define ST_SYN_SENT 2
    #define ST_SYN_RCVD 3
    #define ST_ESTABLISHED 4
    #define ST_FIN_WAIT_1 5            
    #define ST_FIN_WAIT_2 6            
    #define ST_LAST_ACK 7            
    #define ST_TIME_WAIT 8           

    typedef struct {
        uint16_t address;                 
        uint8_t state;
        uint8_t localPort;
        uint8_t remotePort;
        uint8_t opener; // 1 = this node opened the connection (the client)
        uint16_t sendBase; // sequence number of the first data byte we send (initial number + 1)
        uint16_t sequenceNumberReceived; // next byte expected from the peer: the cumulative ACK we send
        uint16_t inBase; // sequence number of the peer's first data byte

        uint8_t wrap; //Whenever it reaches 255 bytes this increments by one
        uint8_t bufferSelf; // Made it so that the node can advertise its own window, and track the other node's window in outPeerWindow

        // variables for the sending direction
        uint16_t outOldestUnAckByte;      
        uint16_t outUnsentByte;           
        uint16_t outQueuedByte;          
        uint16_t outRetainedByte;        
        uint16_t outSenderLimit;          
        uint16_t outPeerWindow; // latest window the peer advertised (not obeyed until flow control)

        uint16_t ackedBytes;              
        uint16_t consumedBytes;           
        uint16_t mismatches; // consumed bytes that did not equal k mod 256
        uint8_t closeCountdown; // ticks left in TIME_WAIT
        uint8_t wantClose; // 1 = FIN may be sent once all accepted data is acknowledged
        uint8_t paused; // 1 = test consumer paused, used by flow control
        uint16_t cwnd; // congestion window 
        uint16_t ssthresh; // slow start threshold 
        uint8_t dupAcks; // duplicate ACKs seen for the current oldest byte
        uint8_t stream;     // 1 = created through Socket: carries real bytes
        uint8_t accepted;   // server side: 1 once accept() returned it
        uint8_t peerFin;    // peer's FIN received
        uint8_t recvHead;   // index of the next byte to read
        uint8_t recvCount;  // bytes received but not yet read 
    } reachableAddresses;

    // One entry per segment that is waiting for an ACK. The timer counts its countdown down, so the wait is always
    // the full timeout, and an ACK switches the entry off, so an acknowledged segment is never resent.
    typedef struct {
        uint8_t connection; // index into location
        uint8_t flags; // what to resend: SYN, SYN|ACK, FIN or DATA
        uint16_t sequenceNumber;          
        uint8_t len; // data bytes
        uint8_t countdown; // ticks left before it is resent
        uint8_t retryAttemptsRemaining;
        uint8_t active;
        uint8_t startingData;
    } slidingWindow;

    reachableAddresses location[NODES];
    slidingWindow slidingWindowOut[TRACKED];
    slidingWindow slidingWindowIn[TRACKED];
    uint8_t packetInfo[PACKET_MAX_PAYLOAD_SIZE];
    uint8_t sendBuf[NODES][BUFFER_SIZE]; // stream byte k sits at k % BUFFER_SIZE
    uint8_t recvBuf[NODES][BUFFER_SIZE];
    bool initialized = FALSE;
    
    //Q2 should have this as 1
    uint8_t dataLoss = 0;
    // uint8_t dataLoss = 1;

    //Q3 should have this as 1
    uint8_t ackLoss = 0;
    // uint8_t ackLoss = 1;
    
    //EC should have this as 1, but normally at 0;
    uint8_t useCongestion = 0;

    //Q4 should have this as 1
    uint8_t flowControl = 0;
    // uint8_t flowControl = 1;

    //Q5 should have each of these individually put to 1 when the user wants to test a component of the question
    uint8_t synAck = 0;
    // uint8_t synAck = 1;
    uint8_t handshakeAck = 0;
    // uint8_t handshakeAck = 1;
    uint8_t closeAck = 0;
    // uint8_t closeAck = 1;


    void put16(uint8_t *b, uint8_t at, uint16_t v) {
        b[at] = (uint8_t) (v >> 8);
        b[at + 1] = (uint8_t) (v & 0xFF);
    }

    uint16_t get16(uint8_t *b, uint8_t at) {
        return (((uint16_t) b[at]) << 8) | b[at + 1];
    }

    // Start the timer the first time transport is used
    void ensureInit() {
        if (initialized) {
            return;
        }
        initialized = TRUE;
        call slidingWindowOutTimer.startPeriodic(TICK_MS);
    }

    void logConn(uint8_t c, char *what) {
        uint32_t currentTime = call slidingWindowOutTimer.getNow();
        dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u %s state=%hhu sendUna=%hu sendNext=%hu recvNext=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, what, location[c].state, location[c].outOldestUnAckByte, location[c].outUnsentByte, location[c].sequenceNumberReceived);
    }

    // Accepted, acknowledged and consumed are three different totals
    void logProgress(uint8_t c) {
        uint32_t currentTime = call slidingWindowOutTimer.getNow();
        dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u PROGRESS accepted=%hu acked=%hu consumed=%hu mismatches=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, location[c].outQueuedByte, location[c].ackedBytes, location[c].consumedBytes, location[c].mismatches);
    }

    void freeConnection(uint8_t c) {
        uint8_t t = 0;
        for (t = 0; t < TRACKED; t++) {
            if (slidingWindowOut[t].active == 1 && slidingWindowOut[t].connection == c) {
                slidingWindowOut[t].active = 0;
            }
        }
        location[c].state = ST_CLOSED;
    }

    // A connection is matched for this node, the local port, the remote node and the remote port
    uint8_t findConnection(uint8_t localPort, uint16_t remoteAddress, uint8_t remotePort) {
        uint8_t i = 0;
        for (i = 0; i < NODES; i++){
            if (location[i].state != ST_CLOSED && location[i].state != ST_LISTEN && location[i].localPort == localPort && location[i].address == remoteAddress && location[i].remotePort == remotePort){
                return i;
            }
        }
        return NODES;
    }

    uint8_t findListener(uint8_t localPort) {
        uint8_t i = 0;
        for (i = 0; i < NODES; i++) {
            if (location[i].state == ST_LISTEN && location[i].localPort == localPort){
                return i;
            }
        }
        return NODES;
    }

    uint8_t allocateConnection() {
        uint8_t i = 0;
        for(i = 0; i < NODES; i++) {
            if(location[i].state == ST_CLOSED) {
                memset(&location[i], 0, sizeof(reachableAddresses)); // every field starts at 0
                return i;
            }
        }
        return NODES;
    }

    // Full project: BUFFER_SIZE minus the bytes received but not yet consumed.
    //Buffer Self will update on its own whenever we either receive data, or print data (receiver) or wheneer we send data (sender)
    uint8_t advertisedWindow(uint8_t c) {
        if (location[c].stream == 1) {
            return BUFFER_SIZE - location[c].recvCount;
        }
        if (location[c].paused == 1) {
            return 0;
        }
        return location[c].bufferSelf;
    }

    // data bytes are generated here: byte k of the stream is k mod 256, so a retransmission rebuilds the same bytes.
    error_t sendSegment(uint8_t c, uint8_t flags, uint16_t seq, uint16_t ack, uint8_t len) {
        uint8_t j = 0;
        uint16_t k = 0;
        
        memset(packetInfo, 0, PACKET_MAX_PAYLOAD_SIZE);
        
        packetInfo[F_SRCPORT] = location[c].localPort;
        packetInfo[F_DESTPORT] = location[c].remotePort;
        packetInfo[F_FLAGS] = flags;
        
        put16(packetInfo, F_SEQ, seq);
        put16(packetInfo, F_ACK, ack);
        
        packetInfo[F_WINDOW] = advertisedWindow(c);
        packetInfo[F_LEN] = len;
        
        if (flags & FLAG_DATA) {
            k = seq - location[c].sendBase;
            for(j = 0; j < len; j++) {
                if (location[c].stream == 1) {
                    packetInfo[F_DATA + j] = sendBuf[c][(k + j) % BUFFER_SIZE];
                } else {
                    packetInfo[F_DATA + j] = (uint8_t) ((k + j) & 0xFF);
                }
            }
        }
        return call IP.sendWithTTL(location[c].address, PROTOCOL_TCP, MAX_TTL, packetInfo);
    }

    // start watching a segment that needs an ACK
    void track(uint8_t c, uint8_t flags, uint16_t seq, uint8_t len) {
        uint8_t t = 0;
        for(t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1); t++){
            if (slidingWindowOut[t].active == 0) {
                slidingWindowOut[t].connection = c;
                slidingWindowOut[t].flags = flags;
                slidingWindowOut[t].sequenceNumber = seq;
                slidingWindowOut[t].len = len;
                slidingWindowOut[t].countdown = RTO_TICKS;
                slidingWindowOut[t].retryAttemptsRemaining = MAX_RETRIES;
                slidingWindowOut[t].active = 1;
                return;
            }
        }
        logConn(c, "no free tracking entry");
    }
    
    //Print any data bytes in order, and shift the data over, while clearing it
    void printData(uint8_t c){
        //Print data, o is the index in slidingWindowIn
        uint8_t o = c * (WINDOW + 1);
        uint8_t t = 0;
        uint8_t start = slidingWindowIn[o].startingData;
        uint8_t len = slidingWindowIn[o].len;
        uint16_t seq = slidingWindowIn[o].sequenceNumber;
        uint8_t flags = slidingWindowIn[o].flags;
        if(location[c].paused == 1){
            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
            return;
        }
        location[c].consumedBytes = location[c].consumedBytes + len;
        location[c].sequenceNumberReceived = seq + len;
        dbg(TRANSPORT_CHANNEL, "Reading Data:");
        for(o = 0; o < len; o++){
            uint8_t value = (uint8_t)(start + o + 1); // Cast into 8 bit to account for wrapping
            if(flags & FLAG_FIN && o + 1 == len){
                dbg_clear(TRANSPORT_CHANNEL, "%hu", (location[c].wrap * 256) + value);
            } else {
                dbg_clear(TRANSPORT_CHANNEL, "%hu,", (location[c].wrap * 256) + value);
            }
            //Prepare for a wraparound of the data
            if(value == 255){
                location[c].wrap = location[c].wrap + 1;
            }
        }
        dbg_clear(TRANSPORT_CHANNEL, "\n");
        
        //Shift over the data
        
        for(t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1) - 1; t++){
            slidingWindowIn[t].active = slidingWindowIn[t + 1].active;
            slidingWindowIn[t].flags = slidingWindowIn[t + 1].flags;
            slidingWindowIn[t].connection = slidingWindowIn[t + 1].connection;
            slidingWindowIn[t].len = slidingWindowIn[t + 1].len;
            slidingWindowIn[t].sequenceNumber = slidingWindowIn[t + 1].sequenceNumber;
            slidingWindowIn[t].startingData = slidingWindowIn[t + 1].startingData;
        }
        //Clear last index
        slidingWindowIn[t].active = 0;
        slidingWindowIn[t].flags = 0;
        slidingWindowIn[t].connection = 0;
        slidingWindowIn[t].len = 0;
        slidingWindowIn[t].sequenceNumber = 0;
        slidingWindowIn[t].startingData = 0;
        //Let the sender know it was acknowledged
        // dbg(TRANSPORT_CHANNEL, "Acknowledging seq number: %hu\n", seq);
        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
        
        //If the new lowest byte is the one expected, recall this function
        if(slidingWindowIn[c * (WINDOW + 1)].active == 1 && slidingWindowIn[c * (WINDOW + 1)].sequenceNumber == location[c].sequenceNumberReceived){
            printData(c);
        }
    }
    
    //This is for the receiver to keep track of its own buffer
    // ================ Might need to account for situation where the receiver is "clogged" with data that isnt next expected byte
    void trackReceiver(uint8_t c, uint8_t flags, uint16_t seq, uint8_t len, uint8_t start) {
        uint8_t t = 0;
        uint8_t position = 0;
        uint8_t stored = 0;
        uint8_t storeEight = 0;
        uint16_t storeSixteen = 0;
        for(t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1); t++){
            if(seq == slidingWindowIn[t].sequenceNumber && slidingWindowIn[t].active == 1){
                //Means already added to the buffer and this is a resend
                return;
            }
            if (slidingWindowIn[t].active == 0) {
                slidingWindowIn[t].connection = c;
                slidingWindowIn[t].flags = flags;
                slidingWindowIn[t].sequenceNumber = seq;
                slidingWindowIn[t].len = len;
                slidingWindowIn[t].active = 1;
                slidingWindowIn[t].startingData = start;
                // dbg(TRANSPORT_CHANNEL, "Added seq: %hu\n", slidingWindowIn[t].sequenceNumber);
                position = t;
                stored = 1;
                t = (c + 1) * (WINDOW + 1);
            }
        }
        //If the data was not stored for whatever reason
        if(stored == 0){
            logConn(c, "no free tracking entry");

        }
    
        //Sort the buffer
        for(t = position; t > (c * (WINDOW + 1)); t--){
            if(slidingWindowIn[t - 1].sequenceNumber > slidingWindowIn[t].sequenceNumber && slidingWindowIn[t].sequenceNumber + BUFFER_SIZE > slidingWindowIn[t-1].sequenceNumber){
                storeEight = slidingWindowIn[t].active;
                slidingWindowIn[t].active = slidingWindowIn[t - 1].active;
                slidingWindowIn[t-1].active = storeEight;

                storeEight = slidingWindowIn[t].flags;
                slidingWindowIn[t].flags = slidingWindowIn[t - 1].flags;
                slidingWindowIn[t-1].flags = storeEight;
    
                storeEight = slidingWindowIn[t].connection;
                slidingWindowIn[t].connection = slidingWindowIn[t - 1].connection;
                slidingWindowIn[t-1].connection = storeEight;
    
                storeEight = slidingWindowIn[t].len;
                slidingWindowIn[t].len = slidingWindowIn[t - 1].len;
                slidingWindowIn[t-1].len = storeEight;

                storeEight = slidingWindowIn[t].startingData;
                slidingWindowIn[t].startingData = slidingWindowIn[t - 1].startingData;
                slidingWindowIn[t-1].startingData = storeEight;
    
                storeSixteen = slidingWindowIn[t].sequenceNumber;
                slidingWindowIn[t].sequenceNumber = slidingWindowIn[t - 1].sequenceNumber;
                slidingWindowIn[t-1].sequenceNumber = storeSixteen;
    
            } else {
                t = (c * (WINDOW + 1));
            }
        }
    
        //If the next byte is the one expected, then prints the data
        if(slidingWindowIn[c * (WINDOW + 1)].sequenceNumber == location[c].sequenceNumberReceived){
            printData(c);
        }
    }

    void reopenWindow(uint8_t c) {
        if (slidingWindowIn[c * (WINDOW + 1)].active == 1 && slidingWindowIn[c * (WINDOW + 1)].sequenceNumber == location[c].sequenceNumberReceived) {
            printData(c);
        } 
        else {
            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
        }
        logConn(c, "WINDOW reopened, update sent");
    }

    event void flowControlTimer.fired(){
        uint8_t c = 0;
        flowControl = 0;
        
        for (c = 0; c < NODES; c++) {
            if (location[c].state == ST_ESTABLISHED && location[c].opener == 0) {
                if (slidingWindowIn[c * (WINDOW + 1)].active == 1 && slidingWindowIn[c * (WINDOW + 1)].sequenceNumber == location[c].sequenceNumberReceived) {
                    printData(c);
                } 
                else {
                    sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                }
                logConn(c, "WINDOW reopened, update sent");
            }
        }
    }

    // Send a SYN, SYN-ACK, FIN or DATA segment and watch it. A pure Ack is never retransmitted.
    void sendTracked(uint8_t c, uint8_t flags, uint16_t seq, uint16_t ack, uint8_t len) {
        sendSegment(c, flags, seq, ack, len);
        track(c, flags, seq, len);
    }




    uint8_t outstandingData(uint8_t c) {
        uint8_t t = 0;
        uint8_t n = 0;
        for (t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1); t++) {
            if(slidingWindowOut[t].active == 1 && slidingWindowOut[t].connection == c && (slidingWindowOut[t].flags & FLAG_DATA)){
                n = n + 1;
            }
        }
        return n;
    }

    // Mid review: only WINDOW (1) segments outstanding.
    // Full project: also keep outstanding bytes within the peer's advertised window (outPeerWindow).
    bool windowAllows(uint8_t c, uint8_t len) {
        return outstandingData(c) < WINDOW;
    }

    void logCwnd(uint8_t c, char *what) {
        uint32_t currentTime = call slidingWindowOutTimer.getNow();
        dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u CWND %s cwnd=%hu ssthresh=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, what, location[c].cwnd, location[c].ssthresh);
    }

    // new ACK: slow start below ssthresh (doubles per round trip), additive increase above it, +1 segment per round trip
    void congestionOnAck(uint8_t c) {
        uint16_t inc = 0;
        if (useCongestion == 0) { return; }
        location[c].dupAcks = 0;
        if (location[c].cwnd < location[c].ssthresh) {
            location[c].cwnd = location[c].cwnd + MAX_DATA;
        } else {
            inc = (MAX_DATA * MAX_DATA) / location[c].cwnd;
            if (inc == 0) { inc = 1; }
            location[c].cwnd = location[c].cwnd + inc;
        }
        if (location[c].cwnd > BUFFER_SIZE) { location[c].cwnd = BUFFER_SIZE; }
    }

    // timeout 
    void congestionOnTimeout(uint8_t c) {
        if (useCongestion == 0) { return; }
        location[c].ssthresh = location[c].cwnd / 2;
        if (location[c].ssthresh < 2 * MAX_DATA) { location[c].ssthresh = 2 * MAX_DATA; }
        location[c].cwnd = MAX_DATA;
        location[c].dupAcks = 0;
        logCwnd(c, "TIMEOUT");
    }

    // 3 duplicate ACKs
    void congestionOnDupAck(uint8_t c) {
        uint8_t t = 0;
        if (useCongestion == 0) { 
            return; 
        }
        location[c].dupAcks = location[c].dupAcks + 1;
        if (location[c].dupAcks != 3) { 
            return; 
        }
        location[c].ssthresh = location[c].cwnd / 2;
        if (location[c].ssthresh < 2 * MAX_DATA) { 
            location[c].ssthresh = 2 * MAX_DATA; 
        }
        location[c].cwnd = location[c].ssthresh;
        for (t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1); t++) {
            if (slidingWindowOut[t].active == 1 && slidingWindowOut[t].connection == c && (slidingWindowOut[t].flags & FLAG_DATA) && slidingWindowOut[t].sequenceNumber == location[c].outOldestUnAckByte) {
                sendSegment(c, slidingWindowOut[t].flags, slidingWindowOut[t].sequenceNumber, location[c].sequenceNumberReceived, slidingWindowOut[t].len);
                slidingWindowOut[t].countdown = RTO_TICKS;
                logConn(c, "FAST_RETRANSMIT");
                t = (c + 1) * (WINDOW + 1);
            }
        }
        logCwnd(c, "3 DUP ACKS");
    }

    // The one retransmission function: runs only when an active entry's countdown reached 0
    void resend(uint8_t t) {
        
        uint8_t c = slidingWindowOut[t].connection;
        if((slidingWindowOut[t].flags & FLAG_DATA) && (slidingWindowOut[t].sequenceNumber != location[c].outOldestUnAckByte)){
            slidingWindowOut[t].countdown = RTO_TICKS;
            return;
        }
        if (slidingWindowOut[t].retryAttemptsRemaining == 0) {
            logConn(c, "FAILED: retries exhausted, connection released");
            freeConnection(c);
            return;
        }
        slidingWindowOut[t].retryAttemptsRemaining = slidingWindowOut[t].retryAttemptsRemaining - 1;
        slidingWindowOut[t].countdown = RTO_TICKS;
        logConn(c, "RETRANSMIT");
        if (slidingWindowOut[t].flags & FLAG_DATA) {
            congestionOnTimeout(c);
        }
        sendSegment(c, slidingWindowOut[t].flags, slidingWindowOut[t].sequenceNumber, location[c].sequenceNumberReceived, slidingWindowOut[t].len);
    }

    // send the next data segment if the window allows, then send the FIN once every byte is acknowledged
    void advanceSender(uint8_t c) {
        uint16_t left = 0;
        uint16_t limit = 0;
        uint8_t len = 0;
        uint8_t flags = FLAG_DATA;
        uint16_t room = 0;
        uint32_t currentTime = call slidingWindowOutTimer.getNow();
        if (location[c].state != ST_ESTABLISHED || (location[c].opener != 1 && location[c].stream == 0)) {
            return;
        }
        limit = location[c].outPeerWindow;
        if (useCongestion == 1 && (location[c].cwnd / MAX_DATA) * MAX_DATA < limit) {
            limit = (location[c].cwnd / MAX_DATA) * MAX_DATA; // whole segments only
        }
        if (limit > location[c].outRetainedByte) {
            room = limit - location[c].outRetainedByte;
        }
        if (location[c].outQueuedByte < location[c].outSenderLimit && room > 0) {
            left = location[c].outSenderLimit - location[c].outQueuedByte;
            len = (left > MAX_DATA) ? MAX_DATA : (uint8_t) left;
            if(len != MAX_DATA && location[c].stream == 0){
                flags = (flags | FLAG_FIN); // Just a way to show this last byte of data
            }
            if(len > room){
                len = (uint8_t) room;
            }
            if (!windowAllows(c, len)) {
                return;
            }

            sendTracked(c, flags, location[c].outUnsentByte, location[c].sequenceNumberReceived, len);
            // dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u DATA_TX seq=%hu len=%hhu outstanding=%hu peerWnd=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, location[c].outUnsentByte, len, location[c].outRetainedByte + len, location[c].outPeerWindow);
            dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u DATA_TX seq=%hu len=%hhu outstanding=%hu peerWnd=%hu cwnd=%hu ssthresh=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, location[c].outUnsentByte, len, location[c].outRetainedByte + len, location[c].outPeerWindow, location[c].cwnd, location[c].ssthresh);
            location[c].outUnsentByte = location[c].outUnsentByte + len;
            location[c].outQueuedByte = location[c].outQueuedByte + len;
            location[c].outRetainedByte = location[c].outRetainedByte + len;
            advanceSender(c);
        } else if (location[c].outQueuedByte == location[c].outSenderLimit && location[c].outRetainedByte == 0 && location[c].wantClose) {
            logProgress(c);
            sendTracked(c, FLAG_FIN, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
            location[c].outUnsentByte = location[c].outUnsentByte + 1;
            location[c].state = (location[c].peerFin == 1) ? ST_LAST_ACK : ST_FIN_WAIT_1;
            logConn(c, "FIN_TX");
        }
    }

        // A valid cumulative ACK switches off every watched segment it covers
    void ackTracked(uint8_t c, uint16_t ack) {
        uint8_t t = 0;
        uint16_t used = 0;
        for (t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1); t++) {
            if (slidingWindowOut[t].active == 1 && slidingWindowOut[t].connection == c) {
                used = (slidingWindowOut[t].flags & (FLAG_SYN | FLAG_FIN)) ? 1 : slidingWindowOut[t].len;
                if (slidingWindowOut[t].sequenceNumber + used <= ack) {
                    slidingWindowOut[t].active = 0;
                }
            }
        }

        //Shift over all the data, then call advanceSender again
        // for(t = c * (WINDOW + 1); t < (c + 1) * (WINDOW + 1) - 1; t++){
        //     if(slidingWindowOut[t].active == 0){
        //         if(slidingWindowOut[t].len == 0){
        //             //Acknowledged all the valid bytes
        //             t = (c + 1) * (WINDOW + 1);
        //         } else {
        //             slidingWindowOut[t].sequenceNumber = slidingWindowOut[t + 1].sequenceNumber;
        //             slidingWindowOut[t].len = slidingWindowOut[t + 1].len;
        //             slidingWindowOut[t + 1].len = 0;
        //             slidingWindowOut[t].countdown = slidingWindowOut[t + 1].countdown;
        //             slidingWindowOut[t].retryAttemptsRemaining = slidingWindowOut[t + 1].retryAttemptsRemaining;
        //         }
        //     }
        // }
        // advanceSender(c);
    }
    // One tick: count every watched segment down, and the closing state
    event void slidingWindowOutTimer.fired() {
        uint8_t i = 0;
        for (i = 0; i < TRACKED; i++) {
            if (slidingWindowOut[i].active == 1) {
                if (slidingWindowOut[i].countdown > 0) {
                    slidingWindowOut[i].countdown = slidingWindowOut[i].countdown - 1;
                }
                if (slidingWindowOut[i].countdown == 0) {
                    resend(i);
                }
            }
        }
        for (i = 0; i < NODES; i++) {
            if(location[i].state == ST_TIME_WAIT) {
                if (location[i].closeCountdown > 0) {
                    location[i].closeCountdown = location[i].closeCountdown - 1;
                }
                if (location[i].closeCountdown == 0) {
                    logConn(i, "TIME_WAIT over, connection released");
                    freeConnection(i);
                }
            }
        }
    }

    // start listening on a port, listener stays after a connection is created.
    command error_t TCP.listen(uint8_t localPort) {
        uint8_t c = 0;
        ensureInit();
        if (findListener(localPort) != NODES) {
            return FAIL;
        }
        c = allocateConnection();
        if (c == NODES) {
            return FAIL;
        }
        location[c].state = ST_LISTEN;
        location[c].localPort = localPort;
        
        dbg(TRANSPORT_CHANNEL, "node %hu LISTEN on port %hhu\n", TOS_NODE_ID, localPort);
        return SUCCESS;
    }

    // The client side: open a connection and send `bytes` test bytes once it is established
    command error_t TCP.startingSend(uint16_t dest, uint8_t srcPort, uint8_t destPort, uint16_t bytes) {
        uint8_t c = 0;
        ensureInit();
        if (findConnection(srcPort, dest, destPort) != NODES) {
            return FAIL;
        }
        c = allocateConnection();
        if (c == NODES) {
            return FAIL;
        }
        location[c].address = dest;
        location[c].localPort = srcPort;
        location[c].remotePort = destPort;
        location[c].state = ST_SYN_SENT;
        location[c].opener = 1;
        location[c].wantClose = (bytes != 0); // bytes == 0 comes from Socket.connect: FIN only when the app closes
        location[c].stream = (bytes == 0); // bytes == 0 comes from Socket.connect: real bytes, FIN only when the app closes
        location[c].sendBase = ISN_CLIENT + 1;
        location[c].outOldestUnAckByte = ISN_CLIENT;
        location[c].outUnsentByte = ISN_CLIENT + 1; // the SYN uses one sequence number
        location[c].outSenderLimit = bytes;
        location[c].outPeerWindow = 0;
        location[c].bufferSelf = BUFFER_SIZE;
        location[c].cwnd = (useCongestion == 1) ? MAX_DATA : BUFFER_SIZE;
        location[c].ssthresh = BUFFER_SIZE;
        
        sendTracked(c, FLAG_SYN, ISN_CLIENT, 0, 0);
        logConn(c, "SYN_TX");
        return SUCCESS;
    }

    // Stop accepting new bytes, drain what was accepted, then the FIN goes out
    command error_t TCP.closeConnection(uint16_t dest, uint8_t srcPort, uint8_t destPort) {
        uint8_t c = findConnection(srcPort, dest, destPort);
        
        if (c == NODES || (location[c].opener != 1 && location[c].stream == 0)) {
            return FAIL;
        }
        
        if (location[c].stream == 0) {
            location[c].outSenderLimit = location[c].outQueuedByte;
        }
        location[c].wantClose = 1;
        logConn(c, "CLOSE requested");
        advanceSender(c);
        return SUCCESS;
    }

    // pause or resume a receiver connection's consumer
    command error_t TCP.consumerControl(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t pause) {
        uint8_t c = findConnection(localPort, remote, remotePort);
        
        if (c == NODES) {
            return FAIL;
        }
        
        location[c].paused = pause;
        dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu<-%hu:%hhu consumer %s\n", TOS_NODE_ID, localPort, remote, remotePort, pause ? "PAUSED" : "RESUMED");
        if (pause == 0) {
            reopenWindow(c);
        }
        return SUCCESS;
    }

    command error_t TCP.listenStream(uint8_t localPort) {
        if (call TCP.listen(localPort) != SUCCESS) {
            return FAIL;
        }
        location[findListener(localPort)].stream = 1;
        return SUCCESS;
    }

    command error_t TCP.stopListen(uint8_t localPort) {
        uint8_t l = findListener(localPort);
        if (l == NODES) {
            return FAIL;
        }
        location[l].state = ST_CLOSED;   // connections it created have their own records
        return SUCCESS;
    }

    command error_t TCP.acceptReady(uint8_t listenPort, uint16_t *remote, uint8_t *remotePort) {
        uint8_t i = 0;
        for (i = 0; i < NODES; i++) {
            if (location[i].state == ST_ESTABLISHED && location[i].stream == 1 && location[i].opener == 0
                && location[i].accepted == 0 && location[i].localPort == listenPort) {
                location[i].accepted = 1;
                *remote = location[i].address;
                *remotePort = location[i].remotePort;
                return SUCCESS;
            }
        }
        return FAIL;
    }

    command int16_t TCP.write(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t *buffer, uint8_t length) {
        uint8_t c = findConnection(localPort, remote, remotePort);
        uint8_t i = 0;
        uint8_t n = 0;
        uint16_t space = 0;
        if (c == NODES || location[c].stream == 0) { return SOCK_ERR_CONN_FAILED; }
        if (location[c].state == ST_SYN_SENT || location[c].state == ST_SYN_RCVD) { return SOCK_WOULD_BLOCK; }
        if (location[c].state != ST_ESTABLISHED || location[c].wantClose == 1) { return SOCK_ERR_STATE; }
        space = BUFFER_SIZE - (location[c].outSenderLimit - location[c].ackedBytes); // written minus acknowledged
        if (space == 0) { return SOCK_WOULD_BLOCK; }
        n = (length < space) ? length : (uint8_t) space;
        for (i = 0; i < n; i++) {
            sendBuf[c][(location[c].outSenderLimit + i) % BUFFER_SIZE] = buffer[i];
        }
        location[c].outSenderLimit = location[c].outSenderLimit + n;
        advanceSender(c);
        return n;
    }

    command int16_t TCP.read(uint8_t localPort, uint16_t remote, uint8_t remotePort, uint8_t *buffer, uint8_t capacity) {
        uint8_t c = findConnection(localPort, remote, remotePort);
        uint8_t i = 0;
        uint8_t n = 0;
        uint8_t before = 0;
        if (c == NODES || location[c].stream == 0) { return SOCK_ERR_CONN_FAILED; }
        if (location[c].state == ST_SYN_SENT || location[c].state == ST_SYN_RCVD) { return SOCK_WOULD_BLOCK; }
        if (location[c].recvCount == 0) {
            return (location[c].peerFin == 1) ? SOCK_EOF : SOCK_WOULD_BLOCK;
        }
        before = BUFFER_SIZE - location[c].recvCount;
        n = (capacity < location[c].recvCount) ? capacity : location[c].recvCount;
        for (i = 0; i < n; i++) {
            buffer[i] = recvBuf[c][location[c].recvHead];
            location[c].recvHead = (location[c].recvHead + 1) % BUFFER_SIZE;
        }
        location[c].recvCount = location[c].recvCount - n;
        location[c].consumedBytes = location[c].consumedBytes + n;
        if (before < MAX_DATA && (BUFFER_SIZE - location[c].recvCount) >= MAX_DATA) {
            // the sender may be stopped on a zero window: tell it there is room again
            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
            logConn(c, "WINDOW reopened, update sent");
        }
        return n;
    }

    // A TCP packet for THIS node arrives from IP (Node.nc passes it here). IP has already routed and relayed it.
    command error_t TCP.receive(pack *package){
        uint8_t seg[PACKET_MAX_PAYLOAD_SIZE];
        uint8_t flags = 0;
        uint8_t srcPort = 0;
        uint8_t destPort = 0;
        uint8_t len = 0;
        uint8_t c = 0;
        uint8_t j = 0;
        uint16_t seq = 0;
        uint16_t ack = 0;
        uint16_t remote = 0;
        uint16_t k = 0;
        uint32_t currentTime = call slidingWindowOutTimer.getNow();

        ensureInit();
        memcpy(seg, package->payload, PACKET_MAX_PAYLOAD_SIZE);        
        
        remote = package->src;
        srcPort = seg[F_SRCPORT];
        destPort = seg[F_DESTPORT];
        flags = seg[F_FLAGS];
        seq = get16(seg, F_SEQ);
        ack = get16(seg, F_ACK);
        len = seg[F_LEN];
        
        if(len > MAX_DATA) {
            dbg(TRANSPORT_CHANNEL, "IGNORED malformed segment from %hu: flags=%hhu len=%hhu\n", remote, flags, len);
            return FAIL;
        }

        c = findConnection(destPort, remote, srcPort);
        if (c == NODES) {
            // No such connection: only a SYN for a listening port may create one
            if ((flags & FLAG_SYN) && !(flags & FLAG_ACK) && findListener(destPort) != NODES) {
                c = allocateConnection();
                if (c == NODES) {
                    dbg(TRANSPORT_CHANNEL, "IGNORED SYN from %hu: connection table full\n", remote);
                    return SUCCESS;
                }
                location[c].address = remote;
                location[c].localPort = destPort;
                location[c].remotePort = srcPort;
                location[c].state = ST_SYN_RCVD;
                location[c].sendBase = ISN_SERVER + 1;
                location[c].outOldestUnAckByte = ISN_SERVER;
                location[c].outUnsentByte = ISN_SERVER + 1;            
                location[c].outPeerWindow = BUFFER_SIZE;
                location[c].sequenceNumberReceived = seq + 1;          
                location[c].inBase = seq + 1;
                location[c].outPeerWindow = seg[F_WINDOW];
                location[c].bufferSelf = BUFFER_SIZE;
                
                location[c].stream = location[findListener(destPort)].stream;
                location[c].cwnd = BUFFER_SIZE;
                location[c].ssthresh = BUFFER_SIZE;
                logConn(c, "SYN_RX, connection allocated");
                sendTracked(c, FLAG_SYN | FLAG_ACK, ISN_SERVER, location[c].sequenceNumberReceived, 0);
                logConn(c, "SYN_ACK_TX");
            } 
            else {
                dbg(TRANSPORT_CHANNEL, "IGNORED segment from %hu:%hhu to port %hhu, no connection\n", remote, srcPort, destPort);
            }
            return SUCCESS;
        }

        switch(location[c].state){
            case ST_SYN_SENT:
                if(synAck == 0){
                    
                    if ((flags & FLAG_SYN) && (flags & FLAG_ACK) && ack == location[c].outUnsentByte) {
                        ackTracked(c, ack);
                        location[c].outOldestUnAckByte = ack;
                        location[c].sequenceNumberReceived = seq + 1;
                        location[c].inBase = seq + 1;
                        location[c].outPeerWindow = seg[F_WINDOW];
                        location[c].state = ST_ESTABLISHED;
                        logConn(c, "SYN_ACK_RX, ESTABLISHED");
                        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        logConn(c, "ACK_TX handshake");
                        advanceSender(c);
                    } 
                    else {
                        dbg(TRANSPORT_CHANNEL, "IGNORED segment in SYN_SENT from %hu: flags=%hhu\n", remote, flags);
                    }
                } else {
                    synAck = 0;
                }
                break;

            case ST_SYN_RCVD:
                if ((flags & FLAG_SYN) && !(flags & FLAG_ACK)) {
                    // a repeated SYN: repeat the answer, never allocate again
                    sendSegment(c, FLAG_SYN | FLAG_ACK, ISN_SERVER, location[c].sequenceNumberReceived, 0);
                    logConn(c, "SYN_RX duplicate, SYN_ACK_TX again");
                } 
                else if(flags == FLAG_ACK && ack == location[c].outUnsentByte) {
                    if(handshakeAck == 0){

                        ackTracked(c, ack);
                        location[c].outOldestUnAckByte = ack;
                        location[c].state = ST_ESTABLISHED;
                        logConn(c, "ACK_RX, ESTABLISHED");
                    } else {
                        handshakeAck = 0;
                    }
                } 
                else {
                    dbg(TRANSPORT_CHANNEL, "IGNORED segment in SYN_RCVD from %hu: flags=%hhu (data before setup is dropped, the client resends it)\n", remote, flags);
                }
                break;

            case ST_ESTABLISHED:
                if ((flags & FLAG_SYN) && (flags & FLAG_ACK)) {
                    // handshake ACK was lost, the peer repeats its SYN-ACK: answer again
                    sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                    logConn(c, "SYN_ACK_RX duplicate, ACK_TX again");
                } 
                else if (flags & FLAG_SYN) {
                    sendSegment(c, FLAG_SYN | FLAG_ACK, location[c].sendBase - 1, location[c].sequenceNumberReceived, 0);
                    logConn(c, "SYN_RX duplicate, SYN_ACK_TX again");
                } 
                else if (flags & FLAG_DATA) {
                    //Need 3 received conditions
                    if(dataLoss == 0){

                        if (location[c].stream == 1) {
                            // accept only the next expected bytes, and only if they fit; always answer with ACK + window
                            if (seq == location[c].sequenceNumberReceived && len <= BUFFER_SIZE - location[c].recvCount) {
                                for (j = 0; j < len; j++) {
                                    recvBuf[c][(location[c].recvHead + location[c].recvCount + j) % BUFFER_SIZE] = seg[F_DATA + j];
                                }
                                location[c].recvCount = location[c].recvCount + len;
                                location[c].sequenceNumberReceived = seq + len;
                            }
                            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        } else if(seq == location[c].sequenceNumberReceived){
                            //Condition 1: Received the next expected sequence number
                            //Print it and all the outstanding data bytes
                            //Step 1 is add to the buffer, then the buffer calls print statement
                            //Send segment is called in the print function
                            trackReceiver(c, flags, seq, len, seg[F_DATA]);
                            
                        } else if(seq > location[c].sequenceNumberReceived){
                            //Condition 2: Received a sequence number thats bigger than expected, meaning add to the buffer, or resent if already there
                            //No need to print at all
                            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                            trackReceiver(c,flags,seq,len, seg[F_DATA]);
                        } else {
                            //Condition 3: Received a sequence number lower than current, meaning resend without doing any computations
                            sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                            dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu<-%hu:%hhu t=%u ACK_TX ack=%hu wnd=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, location[c].sequenceNumberReceived, advertisedWindow(c));
                        }
                    } else {
                        dataLoss = 0;
                    }

                } 
                else if (flags == FLAG_ACK) {
                    // sender: a valid ACK covers new data. Old, duplicate or too-big ACKs are ignored. Never ACK an ACK.
                    if (ackLoss == 0){
                        if (ack >= location[c].outOldestUnAckByte && ack <= location[c].outUnsentByte) {
                            location[c].outPeerWindow = seg[F_WINDOW]; // latest window, relative to this ack
                            /*
                            if (ack > location[c].outOldestUnAckByte) {
                                ackTracked(c, ack);
                                location[c].ackedBytes = location[c].ackedBytes + (ack - location[c].outOldestUnAckByte);
                                location[c].outRetainedByte = location[c].outRetainedByte - (ack - location[c].outOldestUnAckByte);
                                location[c].outOldestUnAckByte = ack;
                            }
                            */
                            if (ack > location[c].outOldestUnAckByte) {
                                ackTracked(c, ack);
                                location[c].ackedBytes = location[c].ackedBytes + (ack - location[c].outOldestUnAckByte);
                                location[c].outRetainedByte = location[c].outRetainedByte - (ack - location[c].outOldestUnAckByte);
                                location[c].outOldestUnAckByte = ack;
                                congestionOnAck(c);
                            } 
                            else if (ack == location[c].outOldestUnAckByte && location[c].outRetainedByte > 0) {
                                congestionOnDupAck(c);
                            }
                            // dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u ACK_RX ack=%hu wnd=%hhu acked=%hu outstanding=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, ack, seg[F_WINDOW], location[c].ackedBytes, location[c].outRetainedByte);
                            dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u ACK_RX ack=%hu wnd=%hhu acked=%hu outstanding=%hu cwnd=%hu ssthresh=%hu\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, ack, seg[F_WINDOW], location[c].ackedBytes, location[c].outRetainedByte, location[c].cwnd, location[c].ssthresh);
                            advanceSender(c);
                        } 
                        else {
                            dbg(TRANSPORT_CHANNEL, "conn=%hu:%hhu->%hu:%hhu t=%u ACK_RX ignored ack=%hu (old, duplicate or beyond what was sent)\n", TOS_NODE_ID, location[c].localPort, location[c].address, location[c].remotePort, currentTime, ack);
                        }
                    } 
                    else {
                        ackLoss = 0;
                    }
                } 
                else if (flags & FLAG_FIN) {
                    if (seq == location[c].sequenceNumberReceived) {
                        location[c].sequenceNumberReceived = seq + 1;
                        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        logConn(c, "FIN_RX, ACK_TX");
                        if (location[c].stream == 1) {
                            location[c].peerFin = 1;       // our FIN waits for the app's close()
                        } else {
                            logProgress(c);
                            // nothing is left to send, so send our FIN now
                            sendTracked(c, FLAG_FIN, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                            location[c].outUnsentByte = location[c].outUnsentByte + 1;
                            location[c].state = ST_LAST_ACK;
                            logConn(c, "FIN_TX");
                        }
                    } 
                    else {
                        // an early FIN must not skip missing data: ask again for what is missing
                        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        logConn(c, "FIN_RX early, ACK_TX of what is expected");
                    }
                }
                break;

            case ST_FIN_WAIT_1:
                if (flags == FLAG_ACK && ack == location[c].outUnsentByte) {
                    ackTracked(c, ack);
                    location[c].outOldestUnAckByte = ack;
                    location[c].state = ST_FIN_WAIT_2;
                    logConn(c, "ACK_RX of our FIN, waiting for the peer's FIN");
                }
                else if ((flags & FLAG_FIN) && !(flags & FLAG_DATA) && seq == location[c].sequenceNumberReceived && ack == location[c].outUnsentByte) {
                    // peer's FIN arrived with the ack of ours, take both at once
                    ackTracked(c, ack);
                    location[c].outOldestUnAckByte = ack;
                    location[c].sequenceNumberReceived = seq + 1;
                    sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                    location[c].state = ST_TIME_WAIT;
                    location[c].closeCountdown = TIME_WAIT_TICKS;
                    logConn(c, "FIN_RX in FIN_WAIT_1, final ACK_TX, TIME_WAIT");
                } 
                else {
                    dbg(TRANSPORT_CHANNEL, "IGNORED segment in FIN_WAIT_1 from %hu: flags=%hhu\n", remote, flags);
                }
                break;

            case ST_FIN_WAIT_2:
            case ST_TIME_WAIT:
                if (flags & FLAG_FIN) {
                    if (seq == location[c].sequenceNumberReceived) {
                        location[c].sequenceNumberReceived = seq + 1;
                        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        location[c].state = ST_TIME_WAIT;
                        location[c].closeCountdown = TIME_WAIT_TICKS;
                        logConn(c, "FIN_RX, final ACK_TX, TIME_WAIT");
                    } 
                    else if (seq + 1 == location[c].sequenceNumberReceived) {
                        // a duplicate of a FIN 
                        sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                        logConn(c, "FIN_RX duplicate, ACK_TX again");
                    }
                }
                break;

            case ST_LAST_ACK:
                if (flags == FLAG_ACK && ack == location[c].outUnsentByte) {
                    if(closeAck == 0){

                        ackTracked(c, ack);
                        logConn(c, "final ACK_RX, connection closed");
                        freeConnection(c);
                    } else {
                        dbg(TRANSPORT_CHANNEL, "LOST ACK ON FINAL PART\n");
                        closeAck = 0;
                    }
                } 
                else if(flags & FLAG_FIN) {
                    // ACK of the client's FIN was lost acknowledge again
                    sendSegment(c, FLAG_ACK, location[c].outUnsentByte, location[c].sequenceNumberReceived, 0);
                    logConn(c, "FIN_RX duplicate, ACK_TX again");
                }
                break;

            default:
                break;
        }
        return SUCCESS;
    }

    // Node.nc hands TCP packets to TCP.receive, so IP's own event is ignored here
    event void IP.receive(pack *myMsg){ }
}