@APP_NAME@ for OpenWrt routers

One of these packages makes a router the VPN gateway of its network: every device behind it uses the VPN, with no app of its own.


What the router needs

  OpenWrt 25.12, 512 MB of memory and 400 MB of free storage.


Which package

  @APP_ASSEMBLY@-openwrt-aarch64.apk   for an ARM64 processor, as most newer routers and the Raspberry Pi 4 and 5 have
  @APP_ASSEMBLY@-openwrt-x86_64.apk    for an Intel or AMD processor, as a mini PC has

  Not sure? This command on the router says which: uname -m


Install it

  1. Copy the package to the router, from a computer on its network:
       scp -O @APP_ASSEMBLY@-openwrt-aarch64.apk root@192.168.1.1:/tmp/

  2. Install it on the router, over SSH as root:
       apk update
       apk add --allow-untrusted /tmp/@APP_ASSEMBLY@-openwrt-aarch64.apk

  3. It prints the address of its page. Open that in a browser on the router's network, set a password, and connect.

  If it names a setting of the router to change first, change it, then run: @APP_COMMAND@ gateway on


Update it

  Install the new package the same way. The settings stay.


Turn it off and on

  @APP_COMMAND@ gateway off    gives the network its ordinary internet back
  @APP_COMMAND@ gateway on


Remove it

  apk del @APP_PACKAGE@
