Test Case A: One Client Node and One Server
Topology File Used: Socket.topo
python script used: testProj4A.py
Description of Script: The script will have a node (1) on ports 10 and 11, to the server node (3) on port 41. We pause the consumption of only consuming the bytes sent from node 1, port 10, while continuing to consume bytes from node 1 port 11, in order to simulate the buffer being filled. After pausing for a bit, we resume consumption of bytes. This script is intended to show the server's ability to accept and distinguish connections from the same node but different ports.
In scenario A, after both connections were accepted at node 3, we paused reads on the server socket for 1:10 (t=678104 node=3 fd=2 PAUSE remote=1:10, with consumer PAUSED from the transport layer at the same moment). The paused socket's receive buffer filled to its 128-byte limit, so the advertised window in the ACKs for 1:10 dropped to 0, and the sendebiffr stopped sending new data until the window reopened. During the pause the other connection was unaffected: 1:11 echoed all 256 bytes. After RESUME remote=1:10 , the first read sent a window update and 1:10 completed its echo. Pausing only stops the application's reads, so ACKs and timers kept running on the paused connection throughout. Pause/resume (1:10 to 3:41): consumer PAUSED (transport layer) and PAUSE remote=1:10 (application) show node 3 stopped reading from that connection, and consumer RESUMED plus RESUME remote=1:10 show it resumed. While paused, the receive buffer for 1:10 filled to 128 bytes.
Simulated Run Time: 300 seconds
Noise Model: no_noise_txt
Commands to start the program:
make micaz sim
python testProj4A.py > testProj4A.txt

Expected Result:
Validating Connection has been established and distinct accepted descriptors:
0:7:45.548828668 DEBUG (1): conn=1:10->3:41 t=476722 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:7:45.548828668 DEBUG (1): t=476722 node=1 fd=1 CONNECT local=10 remote=3:41
0:7:45.722915888 DEBUG (3): conn=3:41->1:10 t=476900 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:7:45.722915888 DEBUG (3): conn=3:41->1:10 t=476900 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:7:45.992523438 DEBUG (1): conn=1:10->3:41 t=477176 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:7:45.992523438 DEBUG (1): conn=1:10->3:41 t=477176 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:7:46.530624617 DEBUG (3): conn=3:41->1:10 t=477727 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:7:46.631836357 DEBUG (3): t=477831 node=3 fd=2 ACCEPT local=3:41 remote=1:10
...
0:7:49.494140788 DEBUG (1): conn=1:11->3:41 t=480762 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:7:49.494140788 DEBUG (1): t=480762 node=1 fd=2 CONNECT local=11 remote=3:41
0:7:49.674713387 DEBUG (3): conn=3:41->1:11 t=480946 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:7:49.674713387 DEBUG (3): conn=3:41->1:11 t=480946 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:7:49.960251128 DEBUG (1): conn=1:11->3:41 t=481239 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:7:49.960251128 DEBUG (1): conn=1:11->3:41 t=481239 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:7:50.329040797 DEBUG (3): conn=3:41->1:11 t=481616 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:7:50.538086357 DEBUG (3): t=481831 node=3 fd=3 ACCEPT local=3:41 remote=1:11

Buffer being full for 1:10->3:41 as indicated by the retransmission of data:
0:9:7.259216535 DEBUG (1): conn=1:11->3:41 t=560393 ACK_RX ack=208 wnd=128 acked=107 outstanding=128 cwnd=128 ssthresh=128
0:9:7.461670181 DEBUG (1): conn=1:11->3:41 t=560600 ACK_RX ack=208 wnd=128 acked=107 outstanding=128 cwnd=128 ssthresh=128
0:9:7.686523857 DEBUG (3): conn=3:41->1:10 t=560831 DATA_TX seq=344 len=11 outstanding=11 peerWnd=128 cwnd=128 ssthresh=128
0:9:7.686523857 DEBUG (3): t=560831 node=3 fd=2 ECHO_WRITE asked=11 wrote=11 remote=1:10
0:9:7.686523857 DEBUG (3): conn=3:41->1:11 t=560831 DATA_TX seq=408 len=11 outstanding=22 peerWnd=107 cwnd=128 ssthresh=128
0:9:7.686523857 DEBUG (3): t=560831 node=3 fd=3 ECHO_WRITE asked=11 wrote=11 remote=1:11
0:9:7.883117915 DEBUG (1): conn=1:10->3:41 t=561032 ACK_RX ack=155 wnd=117 acked=54 outstanding=117 cwnd=128 ssthresh=128
0:9:8.068359518 DEBUG (1): conn=1:11->3:41 t=561222 RETRANSMIT state=4 sendUna=208 sendNext=336 recvNext=408
0:9:8.083923581 DEBUG (1): conn=1:10->3:41 t=561237 ACK_RX ack=155 wnd=128 acked=54 outstanding=117 cwnd=128 ssthresh=128
0:9:8.312500143 DEBUG (1): conn=1:10->3:41 t=561472 RETRANSMIT state=4 sendUna=155 sendNext=272 recvNext=344

Server receiving bytes from both sources:
0:8:54.014648857 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: (A)DEFGHIJK(1)OPQRSTUV
0:8:54.502930107 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: (2)ZABCDEF
0:8:56.456055107 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: (B)JMPSVYBE
0:8:56.944336357 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: (1)QTWZCFIL(2)XADGJMP
0:8:57.432617607 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: S(3)EHKNQTWZ(4)LORUXAD
0:8:57.920898857 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: G(5)SVYBEH
0:8:58.409180107 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: KN(6)ZCFILORU(7)GJMPSVYB(8)NQTWZ
0:8:59.385742607 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: CFI(9)UXADG
0:8:59.874023857 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: G(3)KLMNOPQ

Interleved Process:
0:8:58.409180107 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=1:11: KN(6)ZCFILORU(7)GJMPSVYB(8)NQTWZ
0:8:58.565429830 DEBUG (1): t=551491 node=1 fd=2 WRITE asked=32 wrote=10 total=160 local=11 remote=3:41
0:8:58.565429830 DEBUG (1): t=551491 node=1 fd=2 ECHO_READ got=11 total=11
0:8:58.565429830 DEBUG (1): node=1 fd=2 ECHO_TEXT local=11: (B)JMPSVYBE
0:8:58.653320722 DEBUG (3): conn=3:41->1:10 t=551581 RETRANSMIT state=4 sendUna=323 sendNext=333 recvNext=133
0:8:58.747284163 DEBUG (1): conn=1:11->3:41 t=551677 ACK_RX ack=144 wnd=117 acked=43 outstanding=96 cwnd=128 ssthresh=128
0:8:58.747284163 DEBUG (1): conn=1:11->3:41 t=551677 DATA_TX seq=240 len=11 outstanding=107 peerWnd=117 cwnd=128 ssthresh=128
0:8:58.747284163 DEBUG (1): conn=1:11->3:41 t=551677 DATA_TX seq=251 len=10 outstanding=117 peerWnd=117 cwnd=128 ssthresh=128
0:8:58.897461357 DEBUG (3): conn=3:41->1:11 t=551831 DATA_TX seq=365 len=11 outstanding=75 peerWnd=128 cwnd=128 ssthresh=128
0:8:58.897461357 DEBUG (3): conn=3:41->1:11 t=551831 DATA_TX seq=376 len=11 outstanding=86 peerWnd=128 cwnd=128 ssthresh=128
0:8:58.897461357 DEBUG (3): conn=3:41->1:11 t=551831 DATA_TX seq=387 len=10 outstanding=96 peerWnd=128 cwnd=128 ssthresh=128
0:8:58.897461357 DEBUG (3): t=551831 node=3 fd=3 ECHO_WRITE asked=32 wrote=32 remote=1:11
0:8:59.053711080 DEBUG (1): t=551991 node=1 fd=2 WRITE asked=32 wrote=11 total=171 local=11 remote=3:41
...

Received 256 bytes:
0:10:19.463867607 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: MNOPQRS(3\n
...
0:10:19.463867607 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: MNOPQRS(3\n

Successful close:
0:10:13.253906393 DEBUG (1): conn=1:11->3:41 t=627972 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558
...
0:10:45.968750143 DEBUG (1): conn=1:10->3:41 t=661472 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558

Test Case B: One Client Node and Two Servers
Topology File Used: Socket.topo
python script used: testProj4B.py
Description of Script: The script will have a node (1) on ports 10 and 11, to two servers, node 3:41, and node 4:41 respectively. This test is intended to show that the sender is able to distinguish the destination as to where to send packets from. Along with this, it shows that the descriptors for a node are local rather than attached to the packet, evidenced by both node 3 and 4 using the same numerical value for the descriptor, without causing any issues.
Simulated Run Time: 450 seconds
Noise Model: no_noise_txt
Commands to start the program:
make micaz sim
python testProj4B.py > testProj4B.txt

Expected Result:
Validating Connection has been established and descriptors not required to be distinct:
0:9:23.896484682 DEBUG (1): Socket Client: 1:10 -> 3:41 with tag A
0:9:23.896484682 DEBUG (1): conn=1:10->3:41 t=577430 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:9:23.896484682 DEBUG (1): t=577430 node=1 fd=1 CONNECT local=10 remote=3:41
0:9:24.042297636 DEBUG (3): conn=3:41->1:10 t=577579 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:9:24.042297636 DEBUG (3): conn=3:41->1:10 t=577579 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:9:24.293747207 DEBUG (1): conn=1:10->3:41 t=577836 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:9:24.293747207 DEBUG (1): conn=1:10->3:41 t=577836 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:9:27.568359784 DEBUG (3): conn=3:41->1:10 t=581190 RETRANSMIT state=3 sendUna=300 sendNext=301 recvNext=101
0:9:27.640625143 DEBUG (1): A Command has been Issued.
0:9:27.640625143 DEBUG (1): Socket Client: 1:11 -> 4:41 with tag B
0:9:27.640625143 DEBUG (1): conn=1:11->4:41 t=581264 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:9:27.640625143 DEBUG (1): t=581264 node=1 fd=2 CONNECT local=11 remote=4:41
0:9:27.885513553 DEBUG (1): conn=1:10->3:41 t=581514 SYN_ACK_RX duplicate, ACK_TX again state=4 sendUna=101 sendNext=101 recvNext=301
0:9:27.892883574 DEBUG (4): conn=4:41->1:11 t=581522 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:9:27.892883574 DEBUG (4): conn=4:41->1:11 t=581522 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:9:28.187484999 DEBUG (3): conn=3:41->1:10 t=581823 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:9:28.444763450 DEBUG (1): conn=1:11->4:41 t=582087 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:9:28.444763450 DEBUG (1): conn=1:11->4:41 t=582087 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:9:28.544922294 DEBUG (3): t=582190 node=3 fd=2 ACCEPT local=3:41 remote=1:10
0:9:28.714477782 DEBUG (4): conn=4:41->1:11 t=582363 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:9:28.821289615 DEBUG (4): t=582473 node=4 fd=2 ACCEPT local=4:41 remote=1:11


Both servers receiving bytes:
0:10:32.998047294 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: OPQ(1)UVWX
...
0:10:34.250977115 DEBUG (4): node=4 fd=2 RECEIVED_TEXT remote=1:11: (B)JMPSVYBE(1)QTWZCFIL(2)XADGJMP

Interleved Process:
0:10:32.998047294 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: OPQ(1)UVWX
0:10:33.151855712 DEBUG (1): conn=1:10->3:41 t=648347 ACK_RX ack=187 wnd=117 acked=86 outstanding=106 cwnd=128 ssthresh=128
0:10:33.151855712 DEBUG (1): conn=1:10->3:41 t=648347 DATA_TX seq=293 len=11 outstanding=117 peerWnd=117 cwnd=128 ssthresh=128
0:10:33.470703268 DEBUG (1): t=648674 node=1 fd=1 WRITE asked=32 wrote=11 total=214 local=10 remote=3:41
0:10:33.470703268 DEBUG (1): t=648674 node=1 fd=1 ECHO_READ got=13 total=75
0:10:33.470703268 DEBUG (1): node=1 fd=1 ECHO_TEXT local=10: KLMN(6)RSTUVW
0:10:33.476562643 DEBUG (1): conn=1:10->3:41 t=648680 RETRANSMIT state=4 sendUna=187 sendNext=304 recvNext=376
0:10:33.486328544 DEBUG (3): conn=3:41->1:10 t=648690 DATA_TX seq=419 len=10 outstanding=106 peerWnd=117 cwnd=128 ssthresh=128
0:10:33.486328544 DEBUG (3): t=648690 node=3 fd=2 ECHO_WRITE asked=10 wrote=10 remote=1:10
0:10:33.958984538 DEBUG (1): t=649174 node=1 fd=1 ECHO_READ got=11 total=86
0:10:33.958984538 DEBUG (1): node=1 fd=1 ECHO_TEXT local=10: XY(7)CDEFGH
0:10:34.218750409 DEBUG (3): conn=3:41->1:10 t=649440 RETRANSMIT state=4 sendUna=323 sendNext=429 recvNext=229
0:10:34.250977115 DEBUG (4): t=649473 node=4 fd=2 READ got=32 total=32 remote=1:11
0:10:34.250977115 DEBUG (4): node=4 fd=2 RECEIVED_TEXT remote=1:11: (B)JMPSVYBE(1)QTWZCFIL(2)XADGJMP
0:10:34.259765877 DEBUG (3): conn=3:41->1:10 t=649481 ACK_RX ack=334 wnd=117 acked=33 outstanding=95 cwnd=128 ssthresh=128
0:10:34.447265768 DEBUG (1): t=649674 node=1 fd=1 ECHO_READ got=10 total=96
0:10:34.447265768 DEBUG (1): node=1 fd=1 ECHO_TEXT local=10: IJ(8)NOPQR
0:10:34.530212655 DEBUG (1): conn=1:10->3:41 t=649758 ACK_RX ack=208 wnd=117 acked=107 outstanding=96 cwnd=128 ssthresh=128
0:10:34.530212655 DEBUG (1): conn=1:10->3:41 t=649758 DATA_TX seq=304 len=11 outstanding=107 peerWnd=117 cwnd=128 ssthresh=128
0:10:34.727966558 DEBUG (3): conn=3:41->1:10 t=649961 ACK_RX ack=344 wnd=107 acked=43 outstanding=85 cwnd=128 ssthresh=128
0:10:34.739258365 DEBUG (4): conn=4:41->1:11 t=649973 DATA_TX seq=301 len=11 outstanding=11 peerWnd=128 cwnd=128 ssthresh=128
0:10:34.739258365 DEBUG (4): conn=4:41->1:11 t=649973 DATA_TX seq=312 len=11 outstanding=22 peerWnd=128 cwnd=128 ssthresh=128
0:10:34.739258365 DEBUG (4): conn=4:41->1:11 t=649973 DATA_TX seq=323 len=10 outstanding=32 peerWnd=128 cwnd=128 ssthresh=128
0:10:34.739258365 DEBUG (4): t=649973 node=4 fd=2 ECHO_WRITE asked=32 wrote=32 remote=1:11
0:10:34.822967783 DEBUG (1): conn=1:10->3:41 t=650058 ACK_RX ack=219 wnd=106 acked=118 outstanding=96 cwnd=128 ssthresh=128
0:10:34.935547018 DEBUG (1): conn=1:10->3:41 t=650174 DATA_TX seq=315 len=10 outstanding=106 peerWnd=106 cwnd=128 ssthresh=128
0:10:34.935547018 DEBUG (1): t=650174 node=1 fd=1 WRITE asked=32 wrote=32 total=246 local=10 remote=3:41
0:10:34.941406393 DEBUG (1): conn=1:11->4:41 t=650180 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:10:35.068237574 DEBUG (1): conn=1:10->3:41 t=650309 ACK_RX ack=229 wnd=118 acked=128 outstanding=96 cwnd=128 ssthresh=128
0:10:35.068237574 DEBUG (1): conn=1:10->3:41 t=650309 DATA_TX seq=325 len=11 outstanding=107 peerWnd=118 cwnd=128 ssthresh=128
0:10:35.068237574 DEBUG (1): conn=1:10->3:41 t=650309 DATA_TX seq=336 len=11 outstanding=118 peerWnd=118 cwnd=128 ssthresh=128
0:10:35.423828268 DEBUG (1): t=650674 node=1 fd=1 WRITE asked=10 wrote=10 total=256 local=10 remote=3:41
0:10:35.715820865 DEBUG (4): t=650973 node=4 fd=2 READ got=22 total=54 remote=1:11
0:10:35.715820865 DEBUG (4): node=4 fd=2 RECEIVED_TEXT remote=1:11: S(3)EHKNQTWZ(4)LORUXAD
...

Received 256 bytes:
0:11:17.431641044 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: MNOPQRS(3\n
...
0:11:44.075195865 DEBUG (4): node=4 fd=2 RECEIVED_TEXT remote=1:11: KNQTWZC(3\n

Successful close:
0:11:43.789062643 DEBUG (1): conn=1:10->3:41 t=720680 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558
...
0:12:10.400390768 DEBUG (1): conn=1:11->4:41 t=747930 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558

Test Case C: Two Client Node and One Server
Topology File Used: Socket.topo
python script used: testProj4C.py
Description of Script: The script will have node 1:10 and 4:10 connect to the server of 3:41. This script is intended to validate that we are not distinguishing purely off port number, but also the source node. 
Simulated Run Time: 450 seconds
Noise Model: no_noise_txt
Commands to start the program:
make micaz sim
python testProj4B.py > testProj4B.txt

Expected Result:
Validating Connection has been established and distinct accepted descriptors:
0:9:21.424805231 DEBUG (1): conn=1:10->3:41 t=574899 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:9:21.424805231 DEBUG (1): t=574899 node=1 fd=1 CONNECT local=10 remote=3:41
0:9:21.764831817 DEBUG (3): conn=3:41->1:10 t=575247 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:9:21.764831817 DEBUG (3): conn=3:41->1:10 t=575247 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:9:22.200195564 DEBUG (1): conn=1:10->3:41 t=575693 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:9:22.200195564 DEBUG (1): conn=1:10->3:41 t=575693 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:9:22.619354487 DEBUG (3): conn=3:41->1:10 t=576122 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:9:22.683594169 DEBUG (3): t=576188 node=3 fd=2 ACCEPT local=3:41 remote=1:10
0:9:25.613281670 DEBUG (4): A Command has been Issued.
0:9:25.613281670 DEBUG (4): Socket Client: 4:10 -> 3:41 with tag B
0:9:25.613281670 DEBUG (4): conn=4:10->3:41 t=579187 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:9:25.613281670 DEBUG (4): t=579187 node=4 fd=1 CONNECT local=10 remote=3:41
0:9:25.883529899 DEBUG (3): conn=3:41->4:10 t=579464 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:9:25.883529899 DEBUG (3): conn=3:41->4:10 t=579464 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:9:26.164642560 DEBUG (4): conn=4:10->3:41 t=579752 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:9:26.164642560 DEBUG (4): conn=4:10->3:41 t=579752 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:9:26.459976465 DEBUG (3): conn=3:41->4:10 t=580055 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:9:26.589844169 DEBUG (3): t=580188 node=3 fd=3 ACCEPT local=3:41 remote=4:10

Server receiving bytes from both sources:
0:10:27.625000419 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: G(3)KLMNOPQ
...
0:10:31.042969169 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: (B)DEFGHIJK

Interleved Process:
0:10:31.042969169 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: (B)DEFGHIJK
0:10:31.531250419 DEBUG (3): conn=3:41->4:10 t=646688 DATA_TX seq=301 len=11 outstanding=11 peerWnd=128 cwnd=128 ssthresh=128
0:10:31.531250419 DEBUG (3): t=646688 node=3 fd=3 ECHO_WRITE asked=11 wrote=11 remote=4:10
0:10:31.531250419 DEBUG (3): t=646688 node=3 fd=3 READ got=11 total=22 remote=4:10
0:10:31.531250419 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: (1)OPQRSTUV
0:10:31.593948621 DEBUG (3): conn=3:41->1:10 t=646752 ACK_RX ack=344 wnd=117 acked=43 outstanding=0 cwnd=128 ssthresh=128
0:10:31.846420547 DEBUG (1): conn=1:10->3:41 t=647010 ACK_RX ack=144 wnd=128 acked=43 outstanding=128 cwnd=128 ssthresh=128
0:10:32.019531669 DEBUG (3): conn=3:41->4:10 t=647188 DATA_TX seq=312 len=11 outstanding=22 peerWnd=128 cwnd=128 ssthresh=128
0:10:32.019531669 DEBUG (3): t=647188 node=3 fd=3 ECHO_WRITE asked=11 wrote=11 remote=4:10
0:10:32.019531669 DEBUG (3): t=647188 node=3 fd=3 READ got=10 total=32 remote=4:10
0:10:32.019531669 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: (2)ZABCDEF
0:10:32.152267703 DEBUG (1): conn=1:10->3:41 t=647323 ACK_RX ack=144 wnd=128 acked=43 outstanding=128 cwnd=128 ssthresh=128
0:10:32.507812919 DEBUG (3): conn=3:41->4:10 t=647688 DATA_TX seq=323 len=10 outstanding=32 peerWnd=128 cwnd=128 ssthresh=128
0:10:32.507812919 DEBUG (3): t=647688 node=3 fd=3 ECHO_WRITE asked=10 wrote=10 remote=4:10
0:10:32.507812919 DEBUG (3): t=647688 node=3 fd=3 READ got=32 total=64 remote=4:10
0:10:32.507812919 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: G(3)KLMNOPQR(4)VWXYZABC(5)GHIJKL
0:10:32.750977105 DEBUG (4): conn=4:10->3:41 t=647937 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:10:32.996094169 DEBUG (3): t=648188 node=3 fd=2 READ got=11 total=54 remote=1:10
0:10:32.996094169 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: R(4)VWXYZAB
...

Received 256 bytes:
0:11:19.382812919 DEBUG (3): node=3 fd=3 RECEIVED_TEXT remote=4:10: MNOPQRS(3\n
...
0:11:50.144531669 DEBUG (3): node=3 fd=2 RECEIVED_TEXT remote=1:10: MNOPQRS(3\n

Successful close:
0:12:4.059570855 DEBUG (4): conn=4:10->3:41 t=741437 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558
0:12:16.229492330 DEBUG (1): conn=1:10->3:41 t=753899 TIME_WAIT over, connection released state=8 sendUna=358 sendNext=358 recvNext=558