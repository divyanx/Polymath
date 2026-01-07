import SwiftUI

struct RadarChartView: View {
    let dataPoints: [RadarDataPoint]
    var size: CGFloat = 280
    var animate: Bool = true
    
    @State private var animationProgress: CGFloat = 0
    
    private var numberOfPoints: Int { dataPoints.count }
    private var angleIncrement: Double { 360.0 / Double(numberOfPoints) }
    
    var body: some View {
        ZStack {
            // Background web
            RadarWebView(
                numberOfPoints: numberOfPoints,
                levels: 4,
                size: size
            )
            
            // Data polygon
            RadarPolygon(
                dataPoints: dataPoints,
                size: size,
                progress: animationProgress
            )
            
            // Labels
            RadarLabels(
                dataPoints: dataPoints,
                size: size
            )
            
            // Data points
            RadarPoints(
                dataPoints: dataPoints,
                size: size,
                progress: animationProgress
            )
        }
        .frame(width: size, height: size)
        .onAppear {
            if animate {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.7).delay(0.2)) {
                    animationProgress = 1
                }
            } else {
                animationProgress = 1
            }
        }
    }
}

// MARK: - Radar Web (Background Grid)

struct RadarWebView: View {
    let numberOfPoints: Int
    let levels: Int
    let size: CGFloat
    
    private var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    private var radius: CGFloat { size / 2 - 40 } // Leave room for labels
    
    var body: some View {
        Canvas { context, _ in
            // Draw concentric polygons
            for level in 1...levels {
                let levelRadius = radius * CGFloat(level) / CGFloat(levels)
                let path = polygonPath(radius: levelRadius)
                
                context.stroke(
                    path,
                    with: .color(AppColors.border.opacity(0.5)),
                    lineWidth: level == levels ? 1.5 : 0.5
                )
            }
            
            // Draw spokes
            for i in 0..<numberOfPoints {
                let angle = angleForIndex(i) - 90
                let endPoint = pointOnCircle(angle: angle, radius: radius)
                
                var spokePath = Path()
                spokePath.move(to: center)
                spokePath.addLine(to: endPoint)
                
                context.stroke(
                    spokePath,
                    with: .color(AppColors.border.opacity(0.3)),
                    lineWidth: 0.5
                )
            }
        }
        .frame(width: size, height: size)
    }
    
    private func polygonPath(radius: CGFloat) -> Path {
        var path = Path()
        
        for i in 0..<numberOfPoints {
            let angle = angleForIndex(i) - 90
            let point = pointOnCircle(angle: angle, radius: radius)
            
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        
        return path
    }
    
    private func angleForIndex(_ index: Int) -> Double {
        Double(index) * (360.0 / Double(numberOfPoints))
    }
    
    private func pointOnCircle(angle: Double, radius: CGFloat) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }
}

// MARK: - Data Polygon (Filled Area)

struct RadarPolygon: View {
    let dataPoints: [RadarDataPoint]
    let size: CGFloat
    let progress: CGFloat
    
    private var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    private var radius: CGFloat { size / 2 - 40 }
    private var numberOfPoints: Int { dataPoints.count }
    
    var body: some View {
        Canvas { context, _ in
            let path = dataPath()
            
            let baseColors = dataPoints.map(\.color)
            let gradientColors = baseColors.isEmpty
                ? [AppColors.careerAccent, AppColors.academicAccent]
                : baseColors
            let normalizedColors = gradientColors.count == 1
                ? [gradientColors[0], gradientColors[0]]
                : gradientColors
            
            // Create a subtle multi-domain fill so the polygon doesn't imply a single domain color
            let fillGradient = Gradient(colors: normalizedColors.map { $0.opacity(0.16) })
            let strokeGradient = Gradient(colors: normalizedColors.map { $0.opacity(0.75) })
            
            context.fill(
                path,
                with: .linearGradient(
                    fillGradient,
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: size, y: size)
                )
            )
            
            // Stroke the outline
            context.stroke(
                path,
                with: .linearGradient(
                    strokeGradient,
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: size, y: size)
                ),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size, height: size)
    }
    
    private func dataPath() -> Path {
        var path = Path()
        
        for (index, point) in dataPoints.enumerated() {
            let angle = angleForIndex(index) - 90
            let value = point.value * progress
            let pointRadius = radius * CGFloat(value)
            let position = pointOnCircle(angle: angle, radius: pointRadius)
            
            if index == 0 {
                path.move(to: position)
            } else {
                path.addLine(to: position)
            }
        }
        path.closeSubpath()
        
        return path
    }
    
    private func angleForIndex(_ index: Int) -> Double {
        Double(index) * (360.0 / Double(numberOfPoints))
    }
    
    private func pointOnCircle(angle: Double, radius: CGFloat) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }
}

// MARK: - Labels

struct RadarLabels: View {
    let dataPoints: [RadarDataPoint]
    let size: CGFloat
    
    private var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    private var labelRadius: CGFloat { size / 2 - 10 }
    private var numberOfPoints: Int { dataPoints.count }
    
    var body: some View {
        ForEach(Array(dataPoints.enumerated()), id: \.element.id) { index, point in
            let angle = angleForIndex(index) - 90
            let position = pointOnCircle(angle: angle, radius: labelRadius)
            
            VStack(spacing: 2) {
                Text(point.label)
                    .font(AppTypography.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                
                Text("\(Int(point.value * 100))%")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(point.color)
            }
            .position(position)
        }
    }
    
    private func angleForIndex(_ index: Int) -> Double {
        Double(index) * (360.0 / Double(numberOfPoints))
    }
    
    private func pointOnCircle(angle: Double, radius: CGFloat) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }
}

// MARK: - Data Points (Dots)

struct RadarPoints: View {
    let dataPoints: [RadarDataPoint]
    let size: CGFloat
    let progress: CGFloat
    
    private var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    private var radius: CGFloat { size / 2 - 40 }
    private var numberOfPoints: Int { dataPoints.count }
    
    var body: some View {
        ForEach(Array(dataPoints.enumerated()), id: \.element.id) { index, point in
            let angle = angleForIndex(index) - 90
            let value = point.value * progress
            let position = pointOnCircle(angle: angle, radius: radius * CGFloat(value))
            
            Circle()
                .fill(point.color)
                .frame(width: 10, height: 10)
                .shadow(color: point.color.opacity(0.5), radius: 4)
                .position(position)
        }
    }
    
    private func angleForIndex(_ index: Int) -> Double {
        Double(index) * (360.0 / Double(numberOfPoints))
    }
    
    private func pointOnCircle(angle: Double, radius: CGFloat) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }
}

// MARK: - Preview

#Preview {
    VStack {
        RadarChartView(
            dataPoints: [
                RadarDataPoint(label: "Career", value: 0.85, color: AppColors.careerAccent),
                RadarDataPoint(label: "Health", value: 0.65, color: AppColors.healthAccent),
                RadarDataPoint(label: "Learning", value: 0.78, color: AppColors.academicAccent),
                RadarDataPoint(label: "Creative", value: 0.45, color: AppColors.creativeAccent),
                RadarDataPoint(label: "Mastery", value: 0.55, color: AppColors.masteryAccent)
            ],
            size: 300
        )
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background)
}
