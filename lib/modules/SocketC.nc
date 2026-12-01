

configuration SocketC {
    provides interface Socket;
}

implementation {
    components TCPC;
    SocketP.TCP -> TCPC.TCP;
}