@echo off
set "P=%~dp0www\index.html"
start "" msedge --app="file:///%P%"
