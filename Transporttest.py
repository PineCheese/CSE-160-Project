from TestSim import TestSim

def main():
    s = TestSim();

    s.runTime(1);
    s.loadTopo("line.topo");
    s.loadNoise("no_noise.txt");
    s.bootAll();

    s.addChannel(s.GENERAL_CHANNEL);
    s.addChannel(s.TRANSPORT_CHANNEL);

    s.runTime(25);
    s.ping(1, 4, "Hello");
    s.runTime(10);

    # s.sendCMD(5, 4, "server");
    s.testServer(4);
    s.runTime(2);

    # s.sendCMD(4, 1, "client");
    s.testClient(1)

    s.runTime(75);
    s.testClient(3)

if __name__ == '__main__':
    main()