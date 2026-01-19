#!/bin/bash

# Cable Calculator - Automated Installation/Update Script
# Run this inside your Proxmox LXC container after creation

set -e  # Exit on any error

echo "============================================================================="
echo "  Cable Calculator - Installation/Update Script"
echo "============================================================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "❌ Please run as root (you should already be root in the container)"
    exit 1
fi

# Detect if this is an update or fresh install
if [ -d "/opt/cable-calculator" ] && [ -f "/opt/cable-calculator/package.json" ]; then
    INSTALL_TYPE="update"
    echo "🔄 Existing installation detected - Running UPDATE mode"
    echo ""
else
    INSTALL_TYPE="fresh"
    echo "🆕 No existing installation found - Running FRESH INSTALL mode"
    echo ""
fi

if [ "$INSTALL_TYPE" = "fresh" ]; then
    echo "📦 Step 1/5: Updating system packages..."
    apt update && apt upgrade -y

    echo ""
    echo "📦 Step 2/5: Installing Node.js 18.x..."
    
    # Check if Node.js is already installed
    if command -v node &> /dev/null; then
        NODE_VERSION=$(node --version)
        echo "✅ Node.js already installed: $NODE_VERSION"
    else
        curl -fsSL https://deb.nodesource.com/setup_18.x | bash -
        apt install -y nodejs
        NODE_VERSION=$(node --version)
        NPM_VERSION=$(npm --version)
        echo "✅ Node.js installed: $NODE_VERSION"
        echo "✅ npm installed: $NPM_VERSION"
    fi
else
    echo "⏭️  Skipping system updates (update mode)"
    echo "⏭️  Skipping Node.js installation (already installed)"
fi

echo ""
if [ "$INSTALL_TYPE" = "fresh" ]; then
    echo "📁 Step 3/5: Creating application files..."
else
    echo "📁 Step 3/5: Updating application files..."
    # Stop the service before updating
    if systemctl is-active --quiet cable-calculator; then
        echo "🛑 Stopping cable-calculator service..."
        systemctl stop cable-calculator
    fi
fi

# Create application directory
mkdir -p /opt/cable-calculator/public
cd /opt/cable-calculator

# Create package.json
cat > package.json << 'PKGJSON'
{
  "name": "cable-calculator",
  "version": "1.0.0",
  "description": "Data Center Cable Length Calculator",
  "main": "server.js",
  "scripts": {
    "start": "node server.js"
  },
  "dependencies": {
    "express": "^4.18.2"
  }
}
PKGJSON

# Create server.js
cat > server.js << 'SERVERJS'
const express = require('express');
const path = require('path');
const app = express();
const PORT = process.env.PORT || 80;

app.use(express.static('public'));

app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Cable Calculator running on http://0.0.0.0:${PORT}`);
  console.log(`Access via: http://$(hostname -I | awk '{print $1}'):${PORT}`);
});
SERVERJS

# Create index.html
cat > public/index.html << 'INDEXHTML'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Cable Calculator</title>
  <script crossorigin src="https://unpkg.com/react@18/umd/react.production.min.js"></script>
  <script crossorigin src="https://unpkg.com/react-dom@18/umd/react-dom.production.min.js"></script>
  <script src="https://unpkg.com/@babel/standalone/babel.min.js"></script>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    body { margin: 0; padding: 0; }
  </style>
</head>
<body>
  <div id="root"></div>
  
  <script type="text/babel">
    const { useState, useMemo } = React;

    const Cable = () => (
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
        <path d="M4 9a2 2 0 0 1-2-2V5h6v2a2 2 0 0 1-2 2Z"/>
        <path d="M3 5V3"/>
        <path d="M7 5V3"/>
        <path d="M19 15a2 2 0 0 1 2 2v2h-6v-2a2 2 0 0 1 2-2Z"/>
        <path d="M17 21v-2"/>
        <path d="M21 21v-2"/>
        <path d="M22 19h-6v-2a2 2 0 0 1 2-2h2a2 2 0 0 1 2 2Z"/>
        <path d="M2 5h6v2a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2Z"/>
        <path d="M7 11v1a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2v-1"/>
      </svg>
    );

    const Server = () => (
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
        <rect width="20" height="8" x="2" y="2" rx="2" ry="2"/>
        <rect width="20" height="8" x="2" y="14" rx="2" ry="2"/>
        <line x1="6" x2="6.01" y1="6" y2="6"/>
        <line x1="6" x2="6.01" y1="18" y2="18"/>
      </svg>
    );

    const Network = () => (
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
        <rect x="16" y="16" width="6" height="6" rx="1"/>
        <rect x="2" y="16" width="6" height="6" rx="1"/>
        <rect x="9" y="2" width="6" height="6" rx="1"/>
        <path d="M5 16v-3a1 1 0 0 1 1-1h12a1 1 0 0 1 1 1v3"/>
        <path d="M12 12V8"/>
      </svg>
    );

    const Calculator = () => (
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
        <rect width="16" height="20" x="4" y="2" rx="2"/>
        <line x1="8" x2="16" y1="6" y2="6"/>
        <line x1="16" x2="16" y1="14" y2="18"/>
        <path d="M16 10h.01"/>
        <path d="M12 10h.01"/>
        <path d="M8 10h.01"/>
        <path d="M12 14h.01"/>
        <path d="M8 14h.01"/>
        <path d="M12 18h.01"/>
        <path d="M8 18h.01"/>
      </svg>
    );

    const Download = () => (
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
        <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/>
        <polyline points="7 10 12 15 17 10"/>
        <line x1="12" x2="12" y1="15" y2="3"/>
      </svg>
    );

    const BulkCableCalculator = () => {
      const U_HEIGHT = 0.04445;
      
      const [params, setParams] = useState({
        serverRackU: 42,
        switchRackU: 42,
        sourceToTray: 0.3,
        destToTray: 0.3,
        trayPath: 15,
        slackPct: 10,
        serverStartU: 5,
        serverCount: 20,
        serverHeight: 1,
        switchU: 40
      });

      const [error, setError] = useState('');

      const [detailedMode, setDetailedMode] = useState(false);
      const [serverList, setServerList] = useState([]);

      const generateServerPositions = () => {
        const positions = [];
        
        // Calculate total U needed for all servers
        const totalUNeeded = params.serverCount * params.serverHeight;
        const endU = params.serverStartU + totalUNeeded - 1;
        
        // Check if servers fit in rack
        if (endU > params.serverRackU) {
          setError(`Servers don't fit! Need ${totalUNeeded}U (positions ${params.serverStartU}-${endU}) but rack is only ${params.serverRackU}U`);
          return [];
        } else {
          setError('');
        }
        
        if (params.serverCount === 1) {
          positions.push({
            id: 1,
            name: 'Server-01',
            uPosition: params.serverStartU,
            height: params.serverHeight
          });
          return positions;
        }
        
        // Each server takes serverHeight U's
        for (let i = 0; i < params.serverCount; i++) {
          positions.push({
            id: i + 1,
            name: `Server-${String(i + 1).padStart(2, '0')}`,
            uPosition: params.serverStartU + (i * params.serverHeight),
            height: params.serverHeight
          });
        }
        return positions;
      };

      const calculateCableLength = (serverU, switchU, serverHeight = 1) => {
        // Cable connects at the BOTTOM of the device
        // Distance from bottom of device to top of rack = (RackHeight - BottomUPosition) * U_HEIGHT
        const serverToTop = (params.serverRackU - serverU) * U_HEIGHT;
        const switchToTop = (params.switchRackU - switchU) * U_HEIGHT;
        
        const baseLength = 
          serverToTop + 
          params.sourceToTray + 
          params.trayPath + 
          params.destToTray + 
          switchToTop;
        
        return baseLength * (1 + params.slackPct / 100);
      };

      const stats = useMemo(() => {
        const positions = detailedMode ? serverList : generateServerPositions();
        
        if (positions.length === 0) {
          return {
            positions: [],
            lengths: [],
            minLength: 0,
            maxLength: 0,
            avgLength: 0,
            totalLength: 0,
            grouped: []
          };
        }
        
        const lengths = positions.map(s => 
          calculateCableLength(s.uPosition, params.switchU, s.height || 1)
        );
        
        const minLength = Math.min(...lengths);
        const maxLength = Math.max(...lengths);
        const avgLength = lengths.reduce((a, b) => a + b, 0) / lengths.length;
        const totalLength = lengths.reduce((a, b) => a + b, 0);
        
        const standardLengths = [2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30];
        const grouped = standardLengths.map(stdLen => ({
          length: stdLen,
          count: lengths.filter(l => {
            const prev = standardLengths[standardLengths.indexOf(stdLen) - 1] || 0;
            return l > prev && l <= stdLen;
          }).length
        })).filter(g => g.count > 0);
        
        return { 
          positions, 
          lengths, 
          minLength, 
          maxLength, 
          avgLength, 
          totalLength,
          grouped 
        };
      }, [params, serverList, detailedMode]);

      const updateParam = (key, value) => {
        setParams(prev => ({ ...prev, [key]: parseFloat(value) || 0 }));
      };

      const addServer = () => {
        setServerList(prev => [...prev, {
          id: prev.length + 1,
          name: `Server-${String(prev.length + 1).padStart(2, '0')}`,
          uPosition: 20,
          height: 1
        }]);
      };

      const updateServer = (id, field, value) => {
        setServerList(prev => prev.map(s => 
          s.id === id ? { ...s, [field]: field === 'uPosition' ? parseInt(value) : value } : s
        ));
      };

      const removeServer = (id) => {
        setServerList(prev => prev.filter(s => s.id !== id));
      };

      const exportToCSV = () => {
        const positions = detailedMode ? serverList : generateServerPositions();
        const rows = positions.map((s, i) => 
          `${s.name},${s.uPosition},${stats.lengths[i].toFixed(2)}`
        );
        const csv = 'Server,U Position,Cable Length (m)\n' + rows.join('\n');
        const blob = new Blob([csv], { type: 'text/csv' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'cable-lengths.csv';
        a.click();
      };

      return (
        <div className="min-h-screen bg-gradient-to-br from-slate-50 to-slate-100 p-6">
          <div className="max-w-7xl mx-auto">
            <div className="bg-white rounded-lg shadow-lg p-6 mb-6">
              <div className="flex items-center gap-3 mb-6">
                <Cable />
                <h1 className="text-3xl font-bold text-gray-800">Bulk Cable Calculator</h1>
              </div>

              <div className="flex gap-4 mb-6">
                <button
                  onClick={() => setDetailedMode(false)}
                  className={`px-4 py-2 rounded-lg font-medium transition flex items-center gap-2 ${
                    !detailedMode 
                      ? 'bg-blue-600 text-white' 
                      : 'bg-gray-200 text-gray-700 hover:bg-gray-300'
                  }`}
                >
                  <Calculator />
                  Quick Estimate
                </button>
                <button
                  onClick={() => {
                    setDetailedMode(true);
                    if (serverList.length === 0) setServerList(generateServerPositions());
                  }}
                  className={`px-4 py-2 rounded-lg font-medium transition flex items-center gap-2 ${
                    detailedMode 
                      ? 'bg-blue-600 text-white' 
                      : 'bg-gray-200 text-gray-700 hover:bg-gray-300'
                  }`}
                >
                  <Server />
                  Detailed List
                </button>
              </div>

              {error && (
                <div className="mb-6 p-4 bg-red-50 border border-red-200 rounded-lg">
                  <p className="text-red-800 font-semibold">⚠️ {error}</p>
                </div>
              )}

              <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
                <div className="space-y-4">
                  <h3 className="font-semibold text-gray-700 flex items-center gap-2">
                    <Server />
                    Server Rack (Source)
                  </h3>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Rack Height (U)</label>
                    <input
                      type="number"
                      value={params.serverRackU}
                      onChange={(e) => updateParam('serverRackU', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                  {!detailedMode && (
                    <>
                      <div>
                        <label className="block text-sm text-gray-600 mb-1">Server Count</label>
                        <input
                          type="number"
                          value={params.serverCount}
                          onChange={(e) => updateParam('serverCount', e.target.value)}
                          className="w-full px-3 py-2 border rounded-lg"
                        />
                      </div>
                      <div>
                        <label className="block text-sm text-gray-600 mb-1">Start U Position</label>
                        <input
                          type="number"
                          value={params.serverStartU}
                          onChange={(e) => updateParam('serverStartU', e.target.value)}
                          className="w-full px-3 py-2 border rounded-lg"
                        />
                      </div>
                      <div>
                        <label className="block text-sm text-gray-600 mb-1">Server Height (U)</label>
                        <input
                          type="number"
                          min="1"
                          max="8"
                          value={params.serverHeight}
                          onChange={(e) => updateParam('serverHeight', e.target.value)}
                          className="w-full px-3 py-2 border rounded-lg"
                        />
                      </div>
                    </>
                  )}
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Rack to Tray (m)</label>
                    <input
                      type="number"
                      step="0.1"
                      value={params.sourceToTray}
                      onChange={(e) => updateParam('sourceToTray', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                </div>

                <div className="space-y-4">
                  <h3 className="font-semibold text-gray-700 flex items-center gap-2">
                    <Cable />
                    Cable Path
                  </h3>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Tray Path Length (m)</label>
                    <input
                      type="number"
                      step="0.5"
                      value={params.trayPath}
                      onChange={(e) => updateParam('trayPath', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Slack Percentage (%)</label>
                    <input
                      type="number"
                      value={params.slackPct}
                      onChange={(e) => updateParam('slackPct', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                </div>

                <div className="space-y-4">
                  <h3 className="font-semibold text-gray-700 flex items-center gap-2">
                    <Network />
                    Switch Rack (Dest)
                  </h3>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Rack Height (U)</label>
                    <input
                      type="number"
                      value={params.switchRackU}
                      onChange={(e) => updateParam('switchRackU', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Switch U Position</label>
                    <input
                      type="number"
                      value={params.switchU}
                      onChange={(e) => updateParam('switchU', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                  <div>
                    <label className="block text-sm text-gray-600 mb-1">Rack to Tray (m)</label>
                    <input
                      type="number"
                      step="0.1"
                      value={params.destToTray}
                      onChange={(e) => updateParam('destToTray', e.target.value)}
                      className="w-full px-3 py-2 border rounded-lg"
                    />
                  </div>
                </div>
              </div>
            </div>

            {detailedMode && (
              <div className="bg-white rounded-lg shadow-lg p-6 mb-6">
                <div className="flex justify-between items-center mb-4">
                  <h2 className="text-xl font-bold text-gray-800">Server List</h2>
                  <button
                    onClick={addServer}
                    className="px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700"
                  >
                    + Add Server
                  </button>
                </div>
                <div className="max-h-96 overflow-y-auto">
                  <table className="w-full">
                    <thead className="bg-gray-50 sticky top-0">
                      <tr>
                        <th className="px-4 py-2 text-left text-sm font-semibold text-gray-700">Name</th>
                        <th className="px-4 py-2 text-left text-sm font-semibold text-gray-700">U Position</th>
                        <th className="px-4 py-2 text-left text-sm font-semibold text-gray-700">Cable Length (m)</th>
                        <th className="px-4 py-2"></th>
                      </tr>
                    </thead>
                    <tbody>
                      {serverList.map((server, idx) => (
                        <tr key={server.id} className="border-t">
                          <td className="px-4 py-2">
                            <input
                              type="text"
                              value={server.name}
                              onChange={(e) => updateServer(server.id, 'name', e.target.value)}
                              className="w-full px-2 py-1 border rounded"
                            />
                          </td>
                          <td className="px-4 py-2">
                            <input
                              type="number"
                              value={server.uPosition}
                              onChange={(e) => updateServer(server.id, 'uPosition', e.target.value)}
                              className="w-20 px-2 py-1 border rounded"
                            />
                          </td>
                          <td className="px-4 py-2 font-mono">
                            {stats.lengths[idx]?.toFixed(2)}
                          </td>
                          <td className="px-4 py-2">
                            <button
                              onClick={() => removeServer(server.id)}
                              className="text-red-600 hover:text-red-800"
                            >
                              Remove
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            )}

            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              <div className="bg-white rounded-lg shadow-lg p-6">
                <h2 className="text-xl font-bold text-gray-800 mb-4">Summary Statistics</h2>
                <div className="space-y-3">
                  <div className="flex justify-between items-center p-3 bg-blue-50 rounded">
                    <span className="text-gray-700">Total Connections:</span>
                    <span className="font-bold text-lg">{stats.positions.length}</span>
                  </div>
                  <div className="flex justify-between items-center p-3 bg-green-50 rounded">
                    <span className="text-gray-700">Shortest Cable:</span>
                    <span className="font-bold text-lg">{stats.minLength.toFixed(2)} m</span>
                  </div>
                  <div className="flex justify-between items-center p-3 bg-yellow-50 rounded">
                    <span className="text-gray-700">Average Cable:</span>
                    <span className="font-bold text-lg">{stats.avgLength.toFixed(2)} m</span>
                  </div>
                  <div className="flex justify-between items-center p-3 bg-orange-50 rounded">
                    <span className="text-gray-700">Longest Cable:</span>
                    <span className="font-bold text-lg">{stats.maxLength.toFixed(2)} m</span>
                  </div>
                  <div className="flex justify-between items-center p-3 bg-purple-50 rounded">
                    <span className="text-gray-700">Total Cable Needed:</span>
                    <span className="font-bold text-lg">{stats.totalLength.toFixed(2)} m</span>
                  </div>
                </div>
              </div>

              <div className="bg-white rounded-lg shadow-lg p-6">
                <h2 className="text-xl font-bold text-gray-800 mb-4">Standard Cable Lengths</h2>
                <p className="text-sm text-gray-600 mb-4">Recommended cable purchases (2m increments)</p>
                <div className="space-y-2">
                  {stats.grouped.map(group => (
                    <div key={group.length} className="flex justify-between items-center p-2 border-b">
                      <span className="text-gray-700">{group.length}m cables:</span>
                      <span className="font-bold">{group.count} needed</span>
                    </div>
                  ))}
                </div>
                <button
                  onClick={exportToCSV}
                  className="mt-4 w-full px-4 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 flex items-center justify-center gap-2"
                >
                  <Download />
                  Export to CSV
                </button>
              </div>
            </div>
          </div>
        </div>
      );
    };

    ReactDOM.render(<BulkCableCalculator />, document.getElementById('root'));
  </script>
</body>
</html>
INDEXHTML

echo "✅ Application files created"

echo ""
echo "📦 Step 4/5: Installing Node.js dependencies..."

if [ "$INSTALL_TYPE" = "update" ]; then
    # Clean install for updates
    rm -rf node_modules package-lock.json
    npm install --production
else
    npm install --production
fi

echo ""
echo "🔧 Step 5/5: Setting up systemd service..."

# Create systemd service file
cat > /etc/systemd/system/cable-calculator.service << 'SERVICE'
[Unit]
Description=Cable Calculator Web Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/cable-calculator
ExecStart=/usr/bin/node server.js
Restart=always
RestartSec=10
Environment=NODE_ENV=production
Environment=PORT=80

[Install]
WantedBy=multi-user.target
SERVICE

# Reload systemd
systemctl daemon-reload

if [ "$INSTALL_TYPE" = "fresh" ]; then
    # Enable service to start on boot
    systemctl enable cable-calculator
    echo "✅ Service enabled for auto-start on boot"
fi

# Start the service
systemctl start cable-calculator

# Wait a moment for service to start
sleep 2

# Check if service is running
if systemctl is-active --quiet cable-calculator; then
    echo "✅ Service is running!"
else
    echo "⚠️  Service may have issues, checking status..."
    systemctl status cable-calculator
fi

echo ""
echo "============================================================================="
if [ "$INSTALL_TYPE" = "fresh" ]; then
    echo "  ✅ Installation Complete!"
else
    echo "  ✅ Update Complete!"
fi
echo "============================================================================="
echo ""
echo "📊 Service Status:"
systemctl status cable-calculator --no-pager -l

echo ""
echo "🌐 Access Information:"
CONTAINER_IP=$(hostname -I | awk '{print $1}')
echo "   URL: http://$CONTAINER_IP"
echo ""
echo "📝 Useful Commands:"
echo "   View logs:        journalctl -u cable-calculator -f"
echo "   Restart service:  systemctl restart cable-calculator"
echo "   Stop service:     systemctl stop cable-calculator"
echo "   Start service:    systemctl start cable-calculator"
echo "   Check status:     systemctl status cable-calculator"
if [ "$INSTALL_TYPE" = "fresh" ]; then
    echo "   Update app:       curl -o /root/install.sh [URL] && bash /root/install.sh"
fi
echo ""
echo "📁 Application location: /opt/cable-calculator"
echo ""
if [ "$INSTALL_TYPE" = "fresh" ]; then
    echo "🎉 Open your browser to: http://$CONTAINER_IP"
else
    echo "🎉 Refresh your browser at: http://$CONTAINER_IP"
fi
echo "============================================================================="