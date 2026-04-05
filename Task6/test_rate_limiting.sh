#!/bin/bash

echo "Rate Limiting Test"

pkill nginx 2>/dev/null || true
pkill -f "python3 -m http.server" 2>/dev/null || true

for port in 9001 9002 9003 9004 9005; do
    if ! lsof -i :$port >/dev/null 2>&1; then
        python3 -m http.server $port &
        BACKEND_PID=$!
        BACKEND_PORT=$port
        break
    fi
done
sleep 2

cp Task6/nginx.conf /tmp/test_nginx.conf
sed -i "s/127.0.0.1:8080/127.0.0.1:$BACKEND_PORT/g" /tmp/test_nginx.conf
sed -i "s/127.0.0.1:8081/127.0.0.1:$BACKEND_PORT/g" /tmp/test_nginx.conf  
sed -i "s/127.0.0.1:8082/127.0.0.1:$BACKEND_PORT/g" /tmp/test_nginx.conf
sed -i "s/listen 80;/listen 8091;/g" /tmp/test_nginx.conf

nginx -c /tmp/test_nginx.conf
sleep 2

echo "Test 1: Spam attack (10 quick requests)"
SUCCESS=0
BLOCKED=0
for i in {1..10}; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8091/)
    if [ "$CODE" = "200" ]; then
        echo "Request $i: HTTP $CODE (PASSED)"
        ((SUCCESS++))
    else
        echo "Request $i: HTTP $CODE (BLOCKED)"
        ((BLOCKED++))
    fi
done
echo "Result: Passed: $SUCCESS, Blocked: $BLOCKED"

echo "Test 2: Legal requests (with pauses)"
SUCCESS2=0
for i in {1..3}; do
    echo "Waiting 7 seconds before request $i..."
    sleep 7
    CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8091/)
    if [ "$CODE" = "200" ]; then
        echo "Request $i: HTTP $CODE (PASSED)"
        ((SUCCESS2++))
    else
        echo "Request $i: HTTP $CODE (BLOCKED)"
    fi
done
echo "Result: Passed: $SUCCESS2/3"

nginx -s stop 2>/dev/null || true
kill $BACKEND_PID 2>/dev/null || true

echo "Test completed"
