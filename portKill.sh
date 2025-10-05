#!/bin/bash

PORT=3000

# Find the PID of the process listening on the specified port
PID=$(netstat -ano | grep ":$PORT" | grep LISTENING | awk '{print $5}' | head -n 1 | tr -d '[:space:]')

if [ -z "$PID" ]; then
    echo "No process found listening on port $PORT"
    exit 0
fi

echo "Found process $PID listening on port $PORT"
echo "Killing process..."

# Kill the process
taskkill /F /PID "$PID"

if [ $? -eq 0 ]; then
    echo "Process $PID killed successfully"
else
    echo "Failed to kill process $PID"
    exit 1
fi
