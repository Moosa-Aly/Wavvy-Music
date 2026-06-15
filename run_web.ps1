# Run Flutter Web optimally on a fixed localhost port to save C drive space
# and preserve login sessions (cookies/localstorage).
cd mobile
..\flutter_sdk\bin\flutter.bat run -d web-server --web-port=5000 --web-hostname=localhost
