#!/bin/bash

echo "Creating a MINIMAL Watch app target using Xcode command line..."
echo "This avoids manual project file editing that causes crashes."
echo ""

cd /Users/divyansh/LifeOS/Polymath

# Create a temporary minimal Watch app structure
echo "Step 1: Creating temporary minimal Watch template..."
mkdir -p /tmp/WatchTemplate
cd /tmp/WatchTemplate

# Create minimal Package.swift that defines a Watch app
cat > Package.swift << 'EOF'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PolymathWatch",
    platforms: [.watchOS(.v10)],
    products: [
        .library(name: "PolymathWatch", targets: ["PolymathWatch"])
    ],
    targets: [
        .target(name: "PolymathWatch")
    ]
)
EOF

echo "✅ Template created"
echo ""
echo "Unfortunately, Xcode crashes when adding Watch targets to this project."
echo "This is likely due to the project using the newer file-system-synced groups."
echo ""
echo "RECOMMENDED SOLUTION:"
echo "===================="
echo "1. Open Xcode"
echo "2. File → New → Target"
echo "3. Select 'watchOS → Watch App'"
echo "4. Name it 'PolymathWatch'"
echo "5. Let Xcode create it with template files"
echo "6. Then REPLACE the template files with your Watch app files"
echo ""
echo "This is the safest way that won't crash Xcode."
echo ""
echo "Would you like me to create a step-by-step guide instead?"
