#ANDES Lab - University of California, Merced
#Author: UCM ANDES Lab
#$Author: abeltran2 $
#$LastChangedDate: 2014-08-31 16:06:26 -0700 (Sun, 31 Aug 2014) $
#! /usr/bin/python
import sys
from TOSSIM import *
from CommandMsg import *

class TestSim:
    moteids=[]
    # COMMAND TYPES
    CMD_PING = 0
    CMD_NEIGHBOR_DUMP = 1
    CMD_ROUTE_DUMP=3
    CMD_TEST_CLIENT = 4
    CMD_TEST_SERVER = 5
    CMD_CLIENT_CLOSE = 7
    CMD_CONSUMER_PAUSE = 8
    CMD_CONSUMER_RESUME = 10
    CMD_SOCKET_SERVER = 11
    CMD_SOCKET_CLIENT = 12
    CMD_SOCKET_START = 13

    # CHANNELS - see includes/channels.h
    COMMAND_CHANNEL="command";
    GENERAL_CHANNEL="general";

    # Project 1
    NEIGHBOR_CHANNEL="neighbor";
    FLOODING_CHANNEL="flooding";

    # Project 2
    ROUTING_CHANNEL="routing";

    # Project 3
    TRANSPORT_CHANNEL="transport";

    # Project 4
    SOCKET_CHANNEL = "socket";

    # Personal Debuggin Channels for some of the additional models implemented.
    HASHMAP_CHANNEL="hashmap";

    # Initialize Vars
    numMote=0

    def __init__(self):
        self.t = Tossim([])
        self.r = self.t.radio()

        self.serverNode = None
        self.serverPort = 20

        #Create a Command Packet
        self.msg = CommandMsg()
        self.pkt = self.t.newPacket()
        self.pkt.setType(self.msg.get_amType())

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

    # Load a noise file and apply it.
    def loadNoise(self, noiseFile):
        if self.numMote == 0:
            print "Create a topo first"
            return;

        # Get and Create a Noise Model
        noiseFile = 'noise/'+noiseFile;
        noise = open(noiseFile, "r")
        for line in noise:
            str1 = line.strip()
            if str1:
                val = int(str1)
            for i in self.moteids:
                self.t.getNode(i).addNoiseTraceReading(val)

        for i in self.moteids:
            print "Creating noise model for ",i;
            self.t.getNode(i).createNoiseModel()

    def bootNode(self, nodeID):
        if self.numMote == 0:
            print "Create a topo first"
            return;
        self.t.getNode(nodeID).bootAtTime(1333*nodeID);

    def bootAll(self):
        i=0;
        for i in self.moteids:
            self.bootNode(i);

    def moteOff(self, nodeID):
        self.t.getNode(nodeID).turnOff();

    def moteOn(self, nodeID):
        self.t.getNode(nodeID).turnOn();

    def run(self, ticks):
        for i in range(ticks):
            self.t.runNextEvent()

    # Rough run time. tickPerSecond does not work.
    def runTime(self, amount):
        self.run(amount*1000)

    def _enc16(self,v):
        return chr(v // 250 + 1) + chr(v % 250 + 1)
    
    def testServer(self, node, port = 20):
        self.serverNode = node
        self.serverPort = port
        self.sendCMD(self.CMD_TEST_SERVER, node, chr(port))

    def testClient(self, node, dest = None, srcPort = 10, destPort = None, bytesCount = 1024 ):
        if dest is None:
            dest = self.serverNode
        if destPort is None:
            destPort = self.serverPort
        self.sendCMD(self.CMD_TEST_CLIENT, node, chr(dest) + chr(srcPort) + chr(destPort) + self._enc16(bytesCount) )

    def clientClose(self, node, dest = None, srcPort = 10, destPort = None):
        if dest is None:
            dest = self.serverNode
        if destPort is None:
            destPort = self.serverPort
        self.sendCMD(self.CMD_CLIENT_CLOSE, node, chr(dest) + chr(srcPort) + chr(destPort))

    # runs at the SERVER node: its local port, the client node, the client's port
    def pauseConsumer(self, node, remote, remotePort = 10, localPort = 20):
        self.sendCMD(self.CMD_CONSUMER_PAUSE, node, chr(localPort) + chr(remote) + chr(remotePort))

    def resumeConsumer(self, node, remote, remotePort = 10, localPort = 20):
        self.sendCMD(self.CMD_CONSUMER_RESUME, node, chr(localPort) + chr(remote) + chr(remotePort))

    #for socket communication/project 4
    def socketServer(self, node, port):
        self.serverNode = node
        self.serverPort = port
        self.sendCMD(self.CMD_SOCKET_SERVER, node, chr(port))

    def socketClient(self, node, localPort, serverNode, serverPort, tag):
        self.sendCMD(self.CMD_SOCKET_CLIENT, node, chr(localPort) + chr(serverNode) +  chr(serverPort) +  str(tag))

    def socketStart(self, node, localPort):
        self.sendCMD(self.CMD_SOCKET_START, node, chr(localPort))



    
    # Generic Command
    def sendCMD(self, ID, dest, payloadStr):
        self.msg.set_dest(dest);
        self.msg.set_id(ID);
        self.msg.setString_payload(payloadStr)

        self.pkt.setData(self.msg.data)
        self.pkt.setDestination(dest)
        self.pkt.deliver(dest, self.t.time()+5)

    def ping(self, source, dest, msg):
        self.sendCMD(self.CMD_PING, source, "{0}{1}".format(chr(dest),msg));

    def neighborDMP(self, destination):
        self.sendCMD(self.CMD_NEIGHBOR_DUMP, destination, "neighbor command");

    def routeDMP(self, destination):
        self.sendCMD(self.CMD_ROUTE_DUMP, destination, "routing command");

    def addLink(self, src, link, cost):
        self.r.add(src,link,cost)

    def removeLink(self, src, link):
        self.r.remove(src,link)

    def addChannel(self, channelName, out=sys.stdout):
        print 'Adding Channel', channelName;
        self.t.addChannel(channelName, out);

def main():
    s = TestSim();
    s.runTime(10);
    s.loadTopo("long_line.topo");
    s.loadNoise("no_noise.txt");
    s.bootAll();
    s.addChannel(s.COMMAND_CHANNEL);
    s.addChannel(s.GENERAL_CHANNEL);
    s.addChannel(s.NEIGHBOR_CHANNEL);
    s.addChannel(s.FLOODING_CHANNEL);
    s.addChannel(s.ROUTING_CHANNEL);

    s.runTime(20);
    s.ping(1, 2, "Hello, World");
    s.runTime(10);
    s.ping(1, 3, "Hi!");
    s.runTime(20);

if __name__ == '__main__':
    main()
