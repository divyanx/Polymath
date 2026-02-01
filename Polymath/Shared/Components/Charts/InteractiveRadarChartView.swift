import SwiftUI

struct InteractiveRadarChartView: View {
    @Binding var dataPoints: [RadarDataPoint]
    var size: CGFloat = 300
    var onPointTapped: ((RadarDataPoint) -> Void)?
    
    @State private var selectedPoint: RadarDataPoint?
    @State private var animationProgress: CGFloat = 0
    
    var body: some View {
        ZStack {
            RadarChartView(
                dataPoints: dataPoints,
                size: size,
                animate: false
            )
            .allowsHitTesting(false)
            
            // Tappable overlay points
            ForEach(Array(dataPoints.enumerated()), id: \.element.id) { index, point in
                let angle = angleForIndex(index) - 90
                let position = pointOnCircle(angle: angle, radius: (size / 2 - 40) * CGFloat(point.value))
                
                Circle()
                    .fill(Color.clear)
                    .frame(width: 44, height: 44) // Larger tap target
                    .contentShape(Circle())
                    .position(position)
                    .onTapGesture {
                        select(point: point)
                    }
            }
            
            // Tappable label areas (larger hit targets around the text)
            ForEach(Array(dataPoints.enumerated()), id: \.element.id) { index, point in
                let angle = angleForIndex(index) - 90
                let position = pointOnCircle(angle: angle, radius: labelRadius)
                let hitWidth = max(90, CGFloat(point.label.count) * 8)
                
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: hitWidth, height: 44)
                    .contentShape(Rectangle())
                    .position(position)
                    .onTapGesture {
                        select(point: point)
                    }
            }
            
            // Selection indicator
            if let selected = selectedPoint {
                if let index = dataPoints.firstIndex(where: { $0.id == selected.id }) {
                    let angle = angleForIndex(index) - 90
                    let position = pointOnCircle(angle: angle, radius: (size / 2 - 40) * CGFloat(selected.value))
                    
                    Circle()
                        .stroke(selected.color, lineWidth: 3)
                        .frame(width: 20, height: 20)
                        .position(position)
                        .transition(.scale.combined(with: .opacity))
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 0.8)) {
                animationProgress = 1
            }
        }
    }
    
    private var center: CGPoint { CGPoint(x: size / 2, y: size / 2) }
    private var labelRadius: CGFloat { size / 2 - 10 }
    
    private func angleForIndex(_ index: Int) -> Double {
        Double(index) * (360.0 / Double(dataPoints.count))
    }
    
    private func select(point: RadarDataPoint) {
        withAnimation(.spring(response: 0.3)) {
            selectedPoint = point
        }
        onPointTapped?(point)
    }
    
    private func pointOnCircle(angle: Double, radius: CGFloat) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State var dataPoints = [
            RadarDataPoint(label: "Career", value: 0.85, color: AppColors.careerAccent),
            RadarDataPoint(label: "Health", value: 0.65, color: AppColors.healthAccent),
            RadarDataPoint(label: "Learning", value: 0.78, color: AppColors.academicAccent),
            RadarDataPoint(label: "Creative", value: 0.45, color: AppColors.creativeAccent),
            RadarDataPoint(label: "Mastery", value: 0.55, color: AppColors.masteryAccent)
        ]
        
        var body: some View {
            InteractiveRadarChartView(
                dataPoints: $dataPoints,
                onPointTapped: { point in
                    DebugLog.log("Tapped: \(point.label)")
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColors.background)
        }
    }
    
    return PreviewWrapper()
}
