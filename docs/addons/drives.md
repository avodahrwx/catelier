How full your drives are and how healthy each disk is.

The bar shows how full C: is, or the drive you choose. The popup lists every physical disk with its health, and each of its volumes with a usage bar. Click a volume to open it in Explorer. The icon turns peach or red when a disk is too hot, wearing out or reported unhealthy by Windows, or when a volume is nearly full. The limits are settings, and NVMe drives use their own temperature limits.

The widget refreshes every 60 seconds, and every 5 seconds while its popup is open. It runs a small PowerShell script that reads disks and volumes from Windows, with no admin rights.

For temperature, life, spare area, hours and data written, run LibreHardwareMonitor and turn on Options, Remote Web Server, Run. The widget reads LibreHardwareMonitor's web server at `http://localhost:8085/data.json` and finds every drive by itself. Without it, you still get space and Windows' health status. Nothing is sent anywhere.
