# opz3walfa
Alfa AWUS036AXM mt7921u for orange pi zero 3w debian trixie 13 xfce 6.6.98

Makes the Alfa AWUS036AXM work with orange pi zero 3w debian trixie 13 xfce 6.6.98 debian already has the drivers for this adapter there just disabled 



sudo chmod +x build-mt7921u.sh

sudo ./build-mt7921u.sh


wlan1.sh changes the alfa adapter name from xlc43t43354 to wlan1 make sure to add your adapters MAC to the wlan1.sh save it


sudo chmod +x wlan1.sh

sudo ./wlan1.sh 
