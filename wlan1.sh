sudo tee /etc/systemd/network/10-alfa-wlan1.link > /dev/null << 'EOF'
[Match]
MACAddress=add your alfa address here

[Link]
Name=wlan1
EOF
