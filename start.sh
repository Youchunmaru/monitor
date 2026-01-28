#!/bin/bash

# ==========================================
# 1. SETUP & TRAP (Cleanup on Exit)
# ==========================================
# This ensures that when you press Ctrl+C, all sub-processes (Node, Angular, C++) are killed.
trap "kill 0" EXIT

echo "🚀 Starting Telemetry System..."
echo "=================================="

# ==========================================
# 2. CHECK MONGODB (DOCKER)
# ==========================================
echo "🐳 Checking MongoDB Container..."

# Check if the container is running
if [ "$(docker ps -q -f name=telemetry_mongo)" ]; then
    echo "✅ MongoDB is running."
else
    echo "⚠️  MongoDB is stopped. Starting Docker container..."
    docker compose up -d
    echo "✅ MongoDB started."
fi

# ==========================================
# 3. BUILD C++ CLIENT
# ==========================================
echo "🔨 Compiling C++ Agent..."
cd monitor-telemetry
g++ main.cpp -o machine_agent
if [ $? -eq 0 ]; then
    echo "✅ C++ Build Successful."
else
    echo "❌ C++ Build Failed. Exiting."
    exit 1
fi
cd ..

# ==========================================
# 4. START BACKEND (Node.js)
# ==========================================
echo "📡 Starting Node.js Backend..."
cd monitor-backend
# Run in background (&) and save PID
npx tsx src/server.ts &
BACKEND_PID=$!
cd ..

# Wait a moment for the backend to initialize
sleep 3

# ==========================================
# 5. START C++ AGENT
# ==========================================
echo "🤖 Starting C++ Machine Agent..."
cd monitor-telemetry
./machine_agent &
CPP_PID=$!
cd ..

# ==========================================
# 6. START FRONTEND (Angular)
# ==========================================
echo "🎨 Starting Angular Frontend..."
cd monitor-frontend
# We use --open to automatically open the browser
ng serve --open &
FRONTEND_PID=$!
cd ..

echo "=================================="
echo "✅ ALL SYSTEMS GO!"
echo "   - Backend:  http://localhost:3000"
echo "   - Frontend: http://localhost:4200"
echo "   - Agent:    Active"
echo ""
echo "Press Ctrl+C to stop everything."
echo "=================================="

# Keep the script running to maintain the trap
wait
