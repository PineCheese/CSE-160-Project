

configuration SocketC {
    provides interface Socket;
}
implementation {
    components SocketP;
    Socket = SocketP.Socket;
    components TCPC;
    SocketP.TCP -> TCPC.TCP;
}