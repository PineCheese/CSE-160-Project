module SocketP {
    provides interface Socket;
    uses interface TCP;

}


implementation {

    #define MAXCONNECTIONS 3 // Local, how many active sockets per destination
    #define MAXPORTS 2 // Max total amount of ports in use at once
    #define TOTALINDEX (MAXCONNECTIONS * MAXPORTS)

    //Connection status
    #define C_HANDSHAKING 1
    #define C_READY_TO_ACCEPT 2
    #define C_ACCEPTED 3

    // return codes (TCPP uses the same values)
    #define SOCK_OK 0
    #define SOCK_ERR_INDEX -1
    #define SOCK_ERR_STATE -2
    #define SOCK_ERR_IN_USE -3


    //Descriptors are basically slot in the local table for connections
    typedef struct {
        uint8_t localAddress;
        uint8_t port;
        uint8_t portConnection; // Multiple sockets can go through a single port, so need to have some sort of ID (might change later)
        uint8_t listener; // 1 if its a listener
        uint8_t backlogCapacity; //Max connections that can be held by a listener, should be set to 2 by application?

        //Both are needed to figure out the place where it comes from, since 2 ports from a node can be used at once
        uint8_t peerAddress;
        uint8_t peerPort;

        //Whether the node is being used atm
        uint8_t active;

        //Other variables necessary, will likely need to be changed
        uint8_t connectionState;
        uint8_t applicationOwnership;

    } outgoingSockets;

    outgoingSockets address[TOTALINDEX + 1];

    bool validIndex(uint8_t slot) {
        return slot >= 1 && slot <= TOTALINDEX && address[slot].active == 1;
    }

    command uint8_t Socket.socket() {
        //Find a valid spot and then returns the slot to the application layer
        uint8_t i = 0;
        for(i = 1; i < TOTALINDEX + 1; i++){
            if(address[i].active == 0){
                address[i].active = 1;
                return i;
            }
        }

        //If no slot is found, using slot 0 as a "nothing" for scalability purposes
        return 0;
    }

    command int8_t Socket.bind(uint8_t slot, uint8_t addressReceived, uint8_t portID){
        uint8_t i = 0;
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        if(address[slot].port != 0 || addressReceived != TOS_NODE_ID || portID == 0){
            return SOCK_ERR_STATE;
        }
        //Port already taken by a listener or by a socket that is bound but not connected yet
        for(i = 1; i < TOTALINDEX + 1; i++){
            if(i != slot && address[i].active == 1 && address[i].port == portID && (address[i].connectionState == 0 || address[i].listener == 1)){
                return SOCK_ERR_IN_USE;
            }
        }
        address[slot].localAddress = addressReceived;
        address[slot].port = portID;
        return SOCK_OK;
    }

    command int8_t Socket.listen(uint8_t slot, uint8_t backlog){
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        if(address[slot].port == 0 || address[slot].connectionState != 0 || backlog == 0){
            return SOCK_ERR_STATE;
        }
        if(call TCP.listenStream(address[slot].port) == SUCCESS){
            address[slot].listener = 1;
            address[slot].backlogCapacity = backlog;
            address[slot].connectionState = C_READY_TO_ACCEPT;
            return SOCK_OK;
        }
        return SOCK_ERR_IN_USE;
    }

    //Returns the slot of a new connected socket, or 0 when nothing is ready (would block)
    command uint8_t Socket.accept(uint8_t acceptIndex){
        uint8_t n = 0;
        uint16_t remote = 0;
        uint8_t remotePort = 0;
        if(!validIndex(acceptIndex) || address[acceptIndex].listener == 0){
            return 0;
        }
        n = call Socket.socket();
        if (n == 0) {
            return 0; // table full
        }
        if (call TCP.acceptReady(address[acceptIndex].port, &remote, &remotePort) != SUCCESS) {
            address[n].active = 0;
            return 0;
        }
        address[n].localAddress = TOS_NODE_ID;
        address[n].port = address[acceptIndex].port; // shares the listener's local port
        address[n].peerAddress = remote;
        address[n].peerPort = remotePort;
        address[n].connectionState = C_ACCEPTED;
        return n;
    }

    //Report status based on whether the node was successfully added or not, based on using the TCP send function with a test of 0 bytes
    command error_t Socket.connect(uint8_t slot, uint8_t remoteAddress, uint8_t portID){
        if (!validIndex(slot) || address[slot].port == 0 || address[slot].connectionState != 0 || portID == 0){
            return FAIL;
        } 
        else if(call TCP.startingSend(remoteAddress, address[slot].port, portID, 0) == SUCCESS){
            address[slot].peerAddress = remoteAddress;
            address[slot].peerPort = portID;
            address[slot].connectionState = C_HANDSHAKING;
            return SUCCESS;
        }
        
        return FAIL;
        
    }

    command int16_t Socket.write(uint8_t slot, uint8_t *buffer, uint8_t length){
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        if(address[slot].listener == 1 || address[slot].connectionState == 0 || buffer == NULL){
            return SOCK_ERR_STATE;
        }
        if(length == 0){
            return 0;
        }
        return call TCP.write(address[slot].port, address[slot].peerAddress, address[slot].peerPort, buffer, length);
    }

    command int16_t Socket.read(uint8_t slot, uint8_t *buffer, uint8_t capacity){
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        if(address[slot].listener == 1 || address[slot].connectionState == 0 || buffer == NULL){
            return SOCK_ERR_STATE;
        }
        if(capacity == 0){
            return 0;
        }
        return call TCP.read(address[slot].port, address[slot].peerAddress, address[slot].peerPort, buffer, capacity);
    }

    command int8_t Socket.close(uint8_t slot){
        //Clean up the socket based off slot
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        if(address[slot].listener == 1){
            call TCP.stopListen(address[slot].port); // accepted connections are untouched
        } 
        else if(address[slot].connectionState != 0){
            call TCP.closeConnection(address[slot].peerAddress, address[slot].port, address[slot].peerPort);
        }
        address[slot].localAddress = 0;
        address[slot].port = 0;
        address[slot].portConnection = 0;
        address[slot].peerAddress = 0;
        address[slot].peerPort = 0;
        address[slot].listener = 0;
        address[slot].active = 0;
        address[slot].backlogCapacity = 0;
        address[slot].connectionState = 0;
        address[slot].applicationOwnership = 0;
        return SOCK_OK;
    }
    command int8_t Socket.peer(uint8_t slot, uint8_t *remoteAddress, uint8_t *remotePort){
        if(!validIndex(slot)){
            return SOCK_ERR_INDEX;
        }
        *remoteAddress = address[slot].peerAddress;
        *remotePort = address[slot].peerPort;
        return SOCK_OK;
    }
}