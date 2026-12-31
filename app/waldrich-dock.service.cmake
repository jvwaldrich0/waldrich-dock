[Unit]
Description=Waldrich Dock
PartOf=graphical-session.target waldrich-shell.target
After=graphical-session.target plasma-plasmashell.service

[Service]
ExecStart=@CMAKE_INSTALL_PREFIX@/bin/waldrichdock --no-respawn
Restart=on-failure
RestartSec=1
TimeoutStopSec=10
Slice=session.slice

[Install]
WantedBy=graphical-session.target waldrich-shell.target
