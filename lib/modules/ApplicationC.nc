

configuration ApplicationC {
    provides interface Application;
}

implementation {
    components ApplicationP;
    Application = ApplicationP.Application;

    components SocketC;
    ApplicationP.Socket -> SocketC.Socket;

    components new TimerMilliC() as appTimer;
    ApplicationP.appTimer -> appTimer;
}