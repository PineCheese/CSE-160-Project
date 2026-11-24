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

Test 4: Pausing Data Consumption to fill the buffer
Topology File Used: tuna-melt.topo
Python Script Used: testA.py
Description of Script: The program at the start of the runtime will issue a command to pause the consumption of bytes on the receiver's end in order to advertise that the buffer size is 128. The sender will not attempt to send new data during this time frame. Once the pause is over and the receiver starts consuming bytes, it will advertise to the sender that it can receive data, so that the sender will continue sending data as demonstrated in the receiver printing data which were not part of the first sliding window.

Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Storage Constant: Window size 12 on both sender and receiver end
Commands to start program:
make micaz sim
python testB.py > test4.txt

0:1:45.392579078 DEBUG (4): A Command has been Issued.
0:1:45.392579078 DEBUG (4): Command Type: Client
0:1:45.392579078 DEBUG (4): conn=4:10->1:20 t=107922 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:1:45.793640379 DEBUG (1): conn=1:20->4:10 t=108332 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:1:45.793640379 DEBUG (1): conn=1:20->4:10 t=108332 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=101 len=11 outstanding=11 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=112 len=11 outstanding=22 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=123 len=11 outstanding=33 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=134 len=11 outstanding=44 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=145 len=11 outstanding=55 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=156 len=11 outstanding=66 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=167 len=11 outstanding=77 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=178 len=11 outstanding=88 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=189 len=11 outstanding=99 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=200 len=11 outstanding=110 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=211 len=11 outstanding=121 peerWnd=128
0:1:46.237823817 DEBUG (4): conn=4:10->1:20 t=108787 DATA_TX seq=222 len=7 outstanding=128 peerWnd=128
0:1:46.553986239 DEBUG (1): A Command has been Issued.
0:1:46.553986239 DEBUG (1): conn=1:20<-4:10 consumer PAUSED
0:1:47.246307641 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:47.402847556 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:47.668426763 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:47.920578234 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:48.026886212 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:48.178116117 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:48.385498283 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:48.450668561 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:49.334961080 DEBUG (1): conn=1:20->4:10 t=111959 RETRANSMIT state=3 sendUna=300 sendNext=301 recvNext=101
0:1:49.569458415 DEBUG (4): conn=4:10->1:20 t=112199 SYN_ACK_RX duplicate, ACK_TX again state=4 sendUna=101 sendNext=229 recvNext=301
0:1:49.787109918 DEBUG (4): conn=4:10->1:20 t=112422 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:1:49.956802621 DEBUG (1): conn=1:20->4:10 t=112595 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:1:50.152346026 DEBUG (1): A Command has been Issued.
0:1:50.152346026 DEBUG (1): conn=1:20<-4:10 consumer RESUMED
0:1:50.152346026 DEBUG (1): conn=1:20->4:10 t=112796 WINDOW reopened, update sent state=4 sendUna=301 sendNext=301 recvNext=101
0:1:50.586883942 DEBUG (4): conn=4:10->1:20 t=113240 ACK_RX ack=101 wnd=128 acked=0 outstanding=128
0:1:53.449219293 DEBUG (4): conn=4:10->1:20 t=116172 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:1:53.768570170 DEBUG (1): Reading Data:1,2,3,4,5,6,7,8,9,10,11,
0:1:57.111328668 DEBUG (4): conn=4:10->1:20 t=119922 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:1:57.603348003 DEBUG (1): conn=1:20<-4:10 t=120425 ACK_TX ack=112 wnd=128
0:1:58.126877188 DEBUG (4): conn=4:10->1:20 t=120961 ACK_RX ack=112 wnd=128 acked=11 outstanding=117
0:1:58.126877188 DEBUG (4): conn=4:10->1:20 t=120961 DATA_TX seq=229 len=11 outstanding=128 peerWnd=128
0:2:0.773438043 DEBUG (4): conn=4:10->1:20 t=123672 RETRANSMIT state=4 sendUna=112 sendNext=240 recvNext=301
0:2:1.173462140 DEBUG (1): Reading Data:12,13,14,15,16,17,18,19,20,21,22,
0:2:1.953644198 DEBUG (4): conn=4:10->1:20 t=124880 ACK_RX ack=123 wnd=128 acked=22 outstanding=117
0:2:1.953644198 DEBUG (4): conn=4:10->1:20 t=124880 DATA_TX seq=240 len=11 outstanding=128 peerWnd=128
0:2:4.435547418 DEBUG (4): conn=4:10->1:20 t=127422 RETRANSMIT state=4 sendUna=123 sendNext=251 recvNext=301
0:2:4.873306536 DEBUG (1): Reading Data:23,24,25,26,27,28,29,30,31,32,33,
.....
0:2:49.601547649 DEBUG (4): conn=4:10->1:20 t=173671 ACK_RX ack=229 wnd=128 acked=128 outstanding=128
0:2:49.985153451 DEBUG (1): Reading Data:129,130,131,132,133,134,135,136,137,138,139,
0:2:49.985153451 DEBUG (1): Reading Data:140,141,142,143,144,145,146,147,148,149,150,
0:2:49.985153451 DEBUG (1): Reading Data:151,152,153,154,155,156,157,158,159,160,161,
0:2:49.985153451 DEBUG (1): Reading Data:162,163,164,165,166,167,168,169,170,171,172,
0:2:49.985153451 DEBUG (1): Reading Data:173,174,175,176,177,178,179,180,181,182,183,
0:2:49.985153451 DEBUG (1): Reading Data:184,185,186,187,188,189,190,191,192,193,194,
0:2:49.985153451 DEBUG (1): Reading Data:195,196,197,198,199,200,201,202,203,204,205,
0:2:49.985153451 DEBUG (1): Reading Data:206,207,208,209,210,211,212,213,214,215,216,
0:2:49.985153451 DEBUG (1): Reading Data:217,218,219,220,221,222,223,224,225,226,227,
0:2:49.985153451 DEBUG (1): Reading Data:228,229,230,231,232,233,234,235,236,237,238,

Test 5: Discard of handshake components
Topology File Used: tuna-melt.topo
Python Script Used: testA.py
Description of Script: Specific parts of the TCP handshake will be discarded to illustrate that TCP will resend handshake components without causing errors in the program. We will discard the SYN ACK, the final handshake ACK, and the final close ACK.
For all 3 runs
Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Storage Constant: Window size 12 on both sender and receiver end

For discarding SYN ACK:
ensure lines 117-118 in TCPP.nc look like this
    // uint8_t synAck = 0;
    uint8_t synAck = 1;
Commands to start program:
make micaz sim
python testA.py > test5SYN.txt
Description of SYN ACK being discarded: The receiver notices that it has received a second SYN from the same source, so it discards the SYN and resends the SYN ACK since it realizes that the transmission must have been lost from the receiver to the sender.

0:1:45.440430774 DEBUG (4): conn=4:10->1:20 t=107971 SYN_TX state=2 sendUna=100 sendNext=101 recvNext=0
0:1:45.768997402 DEBUG (1): conn=1:20->4:10 t=108307 SYN_RX, connection allocated state=3 sendUna=300 sendNext=301 recvNext=101
0:1:45.768997402 DEBUG (1): conn=1:20->4:10 t=108307 SYN_ACK_TX state=3 sendUna=300 sendNext=301 recvNext=101
0:1:49.102539605 DEBUG (4): conn=4:10->1:20 t=111721 RETRANSMIT state=2 sendUna=100 sendNext=101 recvNext=0
0:1:49.332763902 DEBUG (1): conn=1:20->4:10 t=111956 SYN_RX duplicate, SYN_ACK_TX again state=3 sendUna=300 sendNext=301 recvNext=101
0:1:49.407226705 DEBUG (1): conn=1:20->4:10 t=112033 RETRANSMIT state=3 sendUna=300 sendNext=301 recvNext=101
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 SYN_ACK_RX, ESTABLISHED state=4 sendUna=101 sendNext=101 recvNext=301
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 ACK_TX handshake state=4 sendUna=101 sendNext=101 recvNext=301
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=101 len=11 outstanding=11 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=112 len=11 outstanding=22 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=123 len=11 outstanding=33 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=134 len=11 outstanding=44 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=145 len=11 outstanding=55 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=156 len=11 outstanding=66 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=167 len=11 outstanding=77 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=178 len=11 outstanding=88 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=189 len=11 outstanding=99 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=200 len=11 outstanding=110 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=211 len=11 outstanding=121 peerWnd=128
0:1:49.605896350 DEBUG (4): conn=4:10->1:20 t=112236 DATA_TX seq=222 len=7 outstanding=128 peerWnd=128
0:1:50.161804464 DEBUG (1): conn=1:20->4:10 t=112805 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:1:50.316513301 DEBUG (1): Reading Data:1,2,3,4,5,6,7,8,9,10,11,

For discarding the final handshake ACK
ensure lines 119-120 in TCPP.nc look like this
    // uint8_t handshakeAck = 0;
    uint8_t handshakeAck = 1;
Commands to start program:
make micaz sim
python testA.py > test5HandshakeAck.txt
Description of SYN ACK being discarded: The receiver will not receive the ACK, so it will discard the data segments which the sender attempted to send, as it is still in the SYN_RCVD state. The sender will resend the last ACK of the handshake, which will cause the receiver to swap to the ST_ESTABLISHED, and will be able to receive data segments now and print them

0:1:49.722412468 DEBUG (4): conn=4:10->1:20 t=112355 DATA_TX seq=222 len=7 outstanding=128 peerWnd=128
0:1:50.182236094 DEBUG (4): conn=4:10->1:20 t=112826 SYN_ACK_RX duplicate, ACK_TX again state=4 sendUna=101 sendNext=229 recvNext=301
0:1:50.626129379 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:50.650238267 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:50.842148071 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:50.911163588 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:51.225509879 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:51.492309793 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:51.638473747 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:51.874115253 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:52.016525594 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:52.070465356 DEBUG (1): IGNORED segment in SYN_RCVD from 4: flags=8 (data before setup is dropped, the client resends it)
0:1:52.105331662 DEBUG (1): conn=1:20->4:10 t=114795 ACK_RX, ESTABLISHED state=4 sendUna=301 sendNext=301 recvNext=101
0:1:53.202148980 DEBUG (4): conn=4:10->1:20 t=115919 RETRANSMIT state=4 sendUna=101 sendNext=229 recvNext=301
0:1:53.774505872 DEBUG (1): Reading Data:1,2,3,4,5,6,7,8,9,10,11,

For discarding Final ACK
ensure lines 121-122 in TCPP.nc look like this
    // uint8_t closeAck = 0;
    uint8_t closeAck = 1;
Commands to start program:
make micaz sim
python testA.py > test5Final.txt
Description of final ACK being discarded: The final ack will be discarded, and a log message will be displayed showing it being discarded. This will cause the sender to retransmit the FIN flag, which will cause the Sender to state it is a duplicate, but still transmit another ACK
0:3:41.326324853 DEBUG (4): conn=4:10->1:20 t=226638 FIN_RX, final ACK_TX, TIME_WAIT state=8 sendUna=1126 sendNext=1126 recvNext=302
0:3:41.690063714 DEBUG (1): LOST ACK ON FINAL PART
0:3:44.379882955 DEBUG (1): conn=1:20->4:10 t=229765 RETRANSMIT state=7 sendUna=301 sendNext=302 recvNext=1126
0:3:48.041992330 DEBUG (1): conn=1:20->4:10 t=233515 RETRANSMIT state=7 sendUna=301 sendNext=302 recvNext=1126
0:3:48.319717807 DEBUG (4): conn=4:10->1:20 t=233799 FIN_RX duplicate, ACK_TX again state=8 sendUna=1126 sendNext=1126 recvNext=302
0:3:48.815582521 DEBUG (1): conn=1:20->4:10 t=234307 final ACK_RX, connection closed state=7 sendUna=301 sendNext=302 recvNext=1126
0:3:55.734375543 DEBUG (4): conn=4:10->1:20 t=241392 TIME_WAIT over, connection released state=8 sendUna=1126 sendNext=1126 recvNext=302

Simulated Run Time: 360 seconds
Noise model: no_noise.txt
Storage Constant: Window size 12 on both sender and receiver end
Commands to start program:
make micaz sim
python testA.py > test5SYN.txt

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
