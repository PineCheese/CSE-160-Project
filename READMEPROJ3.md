Test 1: Display transfer of 1024 bytes
Topology File Used: tuna-melt.topo
Storage Constant: Window size 12 on both sender and receiver end
Python Script Used: testA.py
Description of Script: This is a script intended to display the transfer of 1024 bytes, display the implementation of sliding window policy, and the confirmation that we do not read "extra" bytes by transferring bytes which do not fill up a full packet. In the snippet of the output from test1.txt, it displays the receiver printing out 3 sets of packets at once (indicating that it had 3 packets in its sliding window saved up) and acknowledgeing those packets after printing these out. This shows that more than 1 packet is outstanding at a time.

Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Commands to start program:
make micaz sim
python testA.py > test1.txt

Transmission of the last 30 bytes and the acknowledgements
0:4:45.900985989 DEBUG (1): Reading Data:996,997,998,999,1000,1001,1002,1003,1004,1005,1006,
0:4:45.900985989 DEBUG (1): Reading Data:1007,1008,1009,1010,1011,1012,1013,1014,1015,1016,1017,
0:4:45.900985989 DEBUG (1): Reading Data:1018,1019,1020,1021,1022,1023,1024
0:4:46.304581052 DEBUG (4): conn=4:10->1:20 t=293175 ACK_RX ack=1107 acked=1006 outstanding=18
0:4:46.444168471 DEBUG (4): conn=4:10->1:20 t=293318 ACK_RX ack=1118 acked=1017 outstanding=7
0:4:49.758789605 DEBUG (4): conn=4:10->1:20 t=296713 RETRANSMIT state=4 sendUna=1118 sendNext=1125 recvNext=301
0:4:50.099701168 DEBUG (1): conn=1:20<-4:10 t=297062 ACK_TX ack=1125 wnd=128

Test 2: Intentionally losing a data packet
Topology File Used: tuna-melt.topo
Storage Constant: Window size 12 on both sender and receiver end
Python Script Used: testA.py
Description of Script: The receiver intentionally loses the first data packet it receives from the receiver, but will still accept the data packets which comes after and add it to its own sliding window. It will send an acknowledgement, one sequence number less than expected to the sender, to indicate to the sender that the first data packet was lost, for all packets it receives rather than the acknowledgement it would have sent if it arrived in order. This will cause the sender to resend the first data packet, which when received at the receiver, will print out the data in that packet along with all the other data it had stored up.

Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Commands to start program:
Ensure that the lines of code on ~line 105-106 in TCPP.nc is commented/uncommeted out like this
    // uint8_t dataLoss = 0;
    uint8_t dataLoss = 1;
make micaz sim
python testA.py > test2.txt

Intentionally losing one the first data packet sent
0:1:45.139649154 DEBUG (4): conn=4:10->1:20 t=107663 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:1:45.834778074 DEBUG (1): conn=1:20->4:10 t=108374 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:1:45.834778074 DEBUG (1): conn=1:20->4:10 t=108374 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=101 len=11 outstanding=11 peerWnd=117
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=112 len=11 outstanding=22 peerWnd=106
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=123 len=11 outstanding=33 peerWnd=95
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=134 len=11 outstanding=44 peerWnd=84
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=145 len=11 outstanding=55 peerWnd=73
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=156 len=11 outstanding=66 peerWnd=62
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=167 len=11 outstanding=77 peerWnd=51
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=178 len=11 outstanding=88 peerWnd=40
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=189 len=11 outstanding=99 peerWnd=29
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=200 len=11 outstanding=110 peerWnd=18
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=211 len=11 outstanding=121 peerWnd=7
0:1:46.390991617 DEBUG (4): conn=4:10->1:20 t=108944 DATA_TX seq=222 len=7 outstanding=128 peerWnd=0
0:1:46.843933334 DEBUG (1): conn=1:20->4:10 t=109408 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:1:48.138382334 DEBUG (4): conn=4:10->1:20 t=110733 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:48.474075711 DEBUG (4): conn=4:10->1:20 t=111077 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:49.098129672 DEBUG (4): conn=4:10->1:20 t=111716 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:49.326980988 DEBUG (4): conn=4:10->1:20 t=111950 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:49.546341342 DEBUG (4): conn=4:10->1:20 t=112175 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:49.838135121 DEBUG (4): conn=4:10->1:20 t=112474 ACK_RX ignored ack=101 (old, duplicate or beyond what was sent)
0:1:50.022461480 DEBUG (4): conn=4:10->1:20 t=112663 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:1:50.460785148 DEBUG (1): Reading Data:1,2,3,4,5,6,7,8,9,10,11,
0:1:50.877334961 DEBUG (4): conn=4:10->1:20 t=113538 DATA_TX seq=229 len=11 outstanding=128 peerWnd=0
0:1:50.877334961 DEBUG (4): conn=4:10->1:20 t=113538 ACK_RX ack=112 acked=11 outstanding=128
0:1:51.836273599 DEBUG (4): conn=4:10->1:20 t=114520 ACK_RX ignored ack=112 (old, duplicate or beyond what was sent)
0:1:53.684570855 DEBUG (4): conn=4:10->1:20 t=116413 RETRANSMIT state=4 sendUna=112 sendNext=240 recvNext=301
0:1:54.394134776 DEBUG (1): Reading Data:12,13,14,15,16,17,18,19,20,21,22,
0:1:54.394134776 DEBUG (1): Reading Data:23,24,25,26,27,28,29,30,31,32,33,
0:1:54.394134776 DEBUG (1): Reading Data:34,35,36,37,38,39,40,41,42,43,44,
0:1:54.394134776 DEBUG (1): Reading Data:45,46,47,48,49,50,51,52,53,54,55,
0:1:54.394134776 DEBUG (1): Reading Data:56,57,58,59,60,61,62,63,64,65,66,
0:1:54.394134776 DEBUG (1): Reading Data:67,68,69,70,71,72,73,74,75,76,77,
0:1:54.625854850 DEBUG (4): conn=4:10->1:20 t=117376 DATA_TX seq=240 len=11 outstanding=128 peerWnd=0
0:1:54.625854850 DEBUG (4): conn=4:10->1:20 t=117376 ACK_RX ack=123 acked=22 outstanding=128
0:1:55.260925671 DEBUG (4): conn=4:10->1:20 t=118027 DATA_TX seq=251 len=11 outstanding=106 peerWnd=22
0:1:55.260925671 DEBUG (4): conn=4:10->1:20 t=118027 DATA_TX seq=262 len=11 outstanding=117 peerWnd=11
0:1:55.260925671 DEBUG (4): conn=4:10->1:20 t=118027 DATA_TX seq=273 len=11 outstanding=128 peerWnd=0
0:1:55.260925671 DEBUG (4): conn=4:10->1:20 t=118027 ACK_RX ack=156 acked=55 outstanding=128
0:1:55.509521865 DEBUG (4): conn=4:10->1:20 t=118281 DATA_TX seq=284 len=11 outstanding=128 peerWnd=0
0:1:55.509521865 DEBUG (4): conn=4:10->1:20 t=118281 ACK_RX ack=167 acked=66 outstanding=128
0:1:56.242187885 DEBUG (4): conn=4:10->1:20 t=119031 DATA_TX seq=295 len=11 outstanding=128 peerWnd=0
0:1:56.242187885 DEBUG (4): conn=4:10->1:20 t=119031 ACK_RX ack=178 acked=77 outstanding=128
0:1:56.962097558 DEBUG (4): conn=4:10->1:20 t=119769 ACK_RX ignored ack=178 (old, duplicate or beyond what was sent)
0:1:57.346680230 DEBUG (4): conn=4:10->1:20 t=120163 RETRANSMIT state=4 sendUna=178 sendNext=306 recvNext=301
0:1:57.545807276 DEBUG (4): conn=4:10->1:20 t=120366 ACK_RX ignored ack=178 (old, duplicate or beyond what was sent)
0:1:57.678039929 DEBUG (4): conn=4:10->1:20 t=120502 ACK_RX ignored ack=178 (old, duplicate or beyond what was sent)

Test 3: Intentionally losing first acknowledgement of a data packet
Topology File Used: tuna-melt.topo
Python Script Used: testA.py
Description of Script: The sender will lose the first ACK it receives from the receiver in regards to data transfer. As shown in the code snippet below, the sender will resent the data, which the receiver will ignore in terms of printing out the data/adding it to its sliding window, and instead will choose to resent the acknowledgement. The sender will ignore all acknowledgements it receives until it gets the acknowledgement it is expecting, and once it gets it, then it will start accepting new acknowledgements again, as shown in the code snippet below

Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Storage Constant: Window size 12 on both sender and receiver end
Commands to start program:
Ensure that the lines of code on ~line 109-110 in TCPP.nc is commented/uncommeted out like this
    // uint8_t ackLoss = 0;
    uint8_t ackLoss = 1;
make micaz sim
python testA.py > test3.txt

Intentionally losing first ACK from a data packet being successfully received
0:1:49.026810052 DEBUG (4): conn=4:10->1:20 t=111643 DATA_TX seq=229 len=11 outstanding=95 peerWnd=33
0:1:49.026810052 DEBUG (4): conn=4:10->1:20 t=111643 DATA_TX seq=240 len=11 outstanding=106 peerWnd=22
0:1:49.026810052 DEBUG (4): conn=4:10->1:20 t=111643 DATA_TX seq=251 len=11 outstanding=117 peerWnd=11
0:1:49.026810052 DEBUG (4): conn=4:10->1:20 t=111643 DATA_TX seq=262 len=11 outstanding=128 peerWnd=0
0:1:49.026810052 DEBUG (4): conn=4:10->1:20 t=111643 ACK_RX ack=145 acked=44 outstanding=128
0:1:49.660797506 DEBUG (4): conn=4:10->1:20 t=112292 DATA_TX seq=273 len=11 outstanding=128 peerWnd=0
0:1:49.660797506 DEBUG (4): conn=4:10->1:20 t=112292 ACK_RX ack=156 acked=55 outstanding=128
0:1:49.916733146 DEBUG (4): conn=4:10->1:20 t=112554 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:50.308929798 DEBUG (4): conn=4:10->1:20 t=112956 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:50.399414605 DEBUG (4): conn=4:10->1:20 t=113049 RETRANSMIT state=4 sendUna=156 sendNext=284 recvNext=301
0:1:50.730774281 DEBUG (4): conn=4:10->1:20 t=113388 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:51.106811889 DEBUG (4): conn=4:10->1:20 t=113773 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:51.250473422 DEBUG (4): conn=4:10->1:20 t=113920 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:51.380585121 DEBUG (4): conn=4:10->1:20 t=114053 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:51.417465453 DEBUG (1): Reading Data:56,57,58,59,60,61,62,63,64,65,66,
0:1:51.417465453 DEBUG (1): Reading Data:67,68,69,70,71,72,73,74,75,76,77,
0:1:51.691376101 DEBUG (4): conn=4:10->1:20 t=114371 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:51.981033713 DEBUG (4): conn=4:10->1:20 t=114668 ACK_RX ignored ack=156 (old, duplicate or beyond what was sent)
0:1:52.230331739 DEBUG (4): conn=4:10->1:20 t=114923 DATA_TX seq=284 len=11 outstanding=128 peerWnd=0
0:1:52.230331739 DEBUG (4): conn=4:10->1:20 t=114923 ACK_RX ack=167 acked=66 outstanding=128
0:1:52.489273439 DEBUG (4): conn=4:10->1:20 t=115189 DATA_TX seq=295 len=11 outstanding=128 peerWnd=0
0:1:52.489273439 DEBUG (4): conn=4:10->1:20 t=115189 ACK_RX ack=178 acked=77 outstanding=128

Test 6: Node unreachable to each other
Topology File Used: pizza.topo
Storage Constant: Window size 12 on both sender and receiver end
Python Script Used: testB.py
Description of Script: This test displays the case where a node is unreachable, with the path being analyzed being nodes 1 and 13. Node 13 attempts to send a SYN packet, but it is unable to receive a packet back from Node 1 due to no path existing. Node 13 has attempts to resend the SYN packet every 3.75 seconds, and will attempt to retransmit 5 times. When it has not received a SYN ACK after all 5 retransmits, it assumes the node is now unreachable, thereby stopping its attempts at sending packets, and releasing the connection

Simulated Run Time: 360 seconds
Noise model: meyer-heavy.txt
Commands to start program:
make micaz sim
python testC.py > test6.txt

Retry policy and cleanup
0:3:53.166992361 DEBUG (13): conn=13:10->1:20 t=238762 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:3:56.828126742 DEBUG (13): conn=13:10->1:20 t=242512 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:0.490236117 DEBUG (13): conn=13:10->1:20 t=246262 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:4.152345492 DEBUG (13): conn=13:10->1:20 t=250012 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:7.814454867 DEBUG (13): conn=13:10->1:20 t=253762 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:11.476564242 DEBUG (13): conn=13:10->1:20 t=257512 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:4:15.138673617 DEBUG (13): conn=13:10->1:20 t=261262 FAILED: retries exhausted, connection released state=2 sendUna=100 sendNext=101 recvNext=0
