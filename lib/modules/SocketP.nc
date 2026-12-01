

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


    //Descriptors are basically index in the local table for connections
    typedef struct {
        uint8_t localAddress;
        uint8_t port;
        uint8_t portConnection; // Multiple sockets can go through a single port, so need to have some sort of ID (might change later)
        //Need to have a port have a listener, and support up to 2 connections
        //Listener will be id 0, while the active connections will be 1/2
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

    command uint8_t Socket.socket(){
        //Find a valid spot and then returns the index to the application layer
        uint8_t i = 0;
        for(i = 1; i < TOTALINDEX + 1; i++){
            if(address[i].active == 0){
                address[i].active = 1;
                return i;
            }
        }

        //If no index is found, using index 0 as a "nothing" for scalability purposes
        return 0;
    }

    command void Socket.bind(uint8_t index, uint8_t addressReceived, uint8_t portID){
        address[index].localAddress = addressReceived;
        address[index].port = portID;
    }

    command void Socket.listen(uint8_t index, uint8_t backlog){
        if(call TCP.listen(address[index].port) == SUCCESS){

            address[index].listener = 1;
            address[index].backlogCapacity = backlog;
            address[index].connectionState = C_READY_TO_ACCEPT;
        }
    }
    
    command uint8_t Socket.accept(uint8_t acceptIndex){
        return 0;
    }

    //Report status based on whether the node was successfully added or not, based on using the TCP send function with a test of 0 bytes
    command error_t Socket.connect(uint8_t index, uint8_t remoteAddress, uint8_t portID){
        if(address[index].active == 0){
            return FAIL;
        } else if(call TCP.startingSend(remoteAddress, address[index].port, portID, 0) == SUCCESS){
            address[index].peerAddress = remoteAddress;
            address[index].peerPort = portID;
            address[index].connectionState = C_HANDSHAKING;
            return SUCCESS;
        }
        
        return FAIL;
        
    }

    command uint8_t Socket.write(uint8_t index, uint8_t *buffer, uint8_t length){
        return 0;
    }

    command void Socket.read(uint8_t index, uint8_t *buffer, uint8_t capacity){

    }

    command void Socket.close(uint8_t index){
        //Clean up the socket based off index
        if(index == 0){
            //Somehow called this and had no connection beforehand
            return;
        }
        if(address[index].active == 0){
            return;
        }
        if(address[index].listener == 0 && address[index].connectionState != 0){
            call TCP.closeConnection(address[index].peerAddress, address[index].port, address[index].peerPort);
        }
        address[index].localAddress = 0;
        address[index].port = 0;
        address[index].portConnection = 0;
        address[index].peerAddress = 0;
        address[index].peerPort = 0;
        address[index].listener = 0;
        address[index].active = 0;
        address[index].backlogCapacity = 0;
        address[index].connectionState = 0;
        address[index].applicationOwnership = 0;
    }
}