exec > >(tee out/chrome.txt) 2>&1
D="$HOME/Library/Application Support/SproutProbe"; mkdir -p /tmp/prof/NativeMessagingHosts
cat > /tmp/prof/NativeMessagingHosts/com.local.sproutsaver.json <<J
{"name":"com.local.sproutsaver","description":"p","path":"$D/host/host.sh","type":"stdio","allowed_origins":["chrome-extension://bcidiahbaobcegpipddiaclahocmafgp/"]}
J
mkdir -p /tmp/n && cd /tmp/n && npm init -y >/dev/null && npm i puppeteer-core 2>&1 | tail -1; cd - >/dev/null
cp probe/drive.mjs /tmp/n/; ROOT="$PWD" node /tmp/n/drive.mjs; echo node exit $?
sleep 22; echo '--- host log'; cat /tmp/probe-host.log; ls -l ~/Downloads
sqlite3 "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "select service,client,client_type,auth_value from access where service like '%Downloads%' or client like '%prout%'"
