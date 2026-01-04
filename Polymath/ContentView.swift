import SwiftUI

struct ContentView: View {
    // Animation state for background
    @State private var animateBackground = false
    
    // Drag state for testing refraction
    @State private var dragOffset: CGSize = .zero
    
    var body: some View {
        ZStack {
            // MARK: - Animated Colorful Background
            backgroundView
            
            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    headerSection
                    
                    // RADAR CHART - The beautiful centerpiece!
                    radarChartSection
                    
                    // Draggable Test Area
                    VStack(spacing: 16) {
                        Text("👇 Drag this row to test refraction")
                            .font(AppTypography.caption)
                            .foregroundStyle(.white.opacity(0.8))
                        
                        // Draggable Button Row
                        HStack(spacing: 12) {
                            GlassButton(title: "Drag Me", icon: "hand.draw.fill", tint: .blue) { }
                            GlassButton(title: "Check", icon: "checkmark", tint: .green) { }
                        }
                        .padding()
                        .background(
                            // Container glass to show layered refraction
                            GlassCard(tint: .white.opacity(0.1)) {
                                EmptyView()
                            }
                        )
                        .offset(dragOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    dragOffset = value.translation
                                }
                                .onEnded { _ in
                                    withAnimation(.spring()) {
                                        dragOffset = .zero
                                    }
                                }
                        )
                        .zIndex(100) // Keep on top
                    }
                    .padding(.vertical, 20)
                    
                    // Progress Section
                    progressSection
                    
                    // Domain Badges
                    domainSection
                }
                .padding()
            }
        }
        .onAppear {
            animateBackground = true
        }
    }
    
    // MARK: - Animated Colorful Background
    
    private var backgroundView: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                    Color(red: 0.05, green: 0.1, blue: 0.25),
                    Color(red: 0.02, green: 0.15, blue: 0.2)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Moving colorful orbs
            Circle()
                .fill(Color.purple.opacity(0.4))
                .frame(width: 400)
                .blur(radius: 100)
                .offset(x: animateBackground ? -150 : -50, y: animateBackground ? -300 : -200)
                .animation(.easeInOut(duration: 7).repeatForever(autoreverses: true), value: animateBackground)
            
            Circle()
                .fill(Color.blue.opacity(0.3))
                .frame(width: 350)
                .blur(radius: 90)
                .offset(x: animateBackground ? 200 : 100, y: animateBackground ? -100 : -150)
                .animation(.easeInOut(duration: 8).repeatForever(autoreverses: true), value: animateBackground)
            
            Circle()
                .fill(Color.cyan.opacity(0.35))
                .frame(width: 300)
                .blur(radius: 80)
                .offset(x: animateBackground ? -100 : 0, y: animateBackground ? 200 : 150)
                .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: animateBackground)
            
            Circle()
                .fill(Color.pink.opacity(0.25))
                .frame(width: 250)
                .blur(radius: 70)
                .offset(x: animateBackground ? 150 : 50, y: animateBackground ? 400 : 300)
                .animation(.easeInOut(duration: 9).repeatForever(autoreverses: true), value: animateBackground)
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("PolymathOS")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            Text("Multi-Dimensional Life Dashboard")
                .font(AppTypography.body)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(.top, 40)
    }
    
    // MARK: - Glass Cards Section
    
    private var glassCardsSection: some View {
        VStack(spacing: 20) {
            // Subtle Glass
            GlassCardSubtle(tint: .white) {
                HStack {
                    Image(systemName: "sparkles")
                    Text("Subtle Glass - Nearly Invisible")
                    Spacer()
                }
                .foregroundStyle(.white.opacity(0.9))
            }
            
            // Regular Tinted Glass
            GlassCard(tint: .purple) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "cube.transparent")
                            .font(.title2)
                        Text("Transparent Glass")
                            .font(AppTypography.headline)
                    }
                    Text("You can see the colorful background through me")
                        .font(AppTypography.caption)
                        .opacity(0.8)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // Elevated Glass with Glow
            GlassCardElevated(tint: .cyan) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "briefcase.fill")
                            .font(.title2)
                        Text("Career Domain")
                            .font(AppTypography.headline)
                        Spacer()
                        Text("85%")
                            .font(AppTypography.title)
                    }
                    
                    Text("Interactive elevated glass with subtle glow")
                        .font(AppTypography.caption)
                        .opacity(0.8)
                    
                    // Progress bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(.white.opacity(0.2))
                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(
                                        colors: [.cyan, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * 0.85)
                        }
                    }
                    .frame(height: 6)
                }
                .foregroundStyle(.white)
            }
        }
    }
    
    // MARK: - Progress Section
    
    private var progressSection: some View {
        GlassCard(tint: .blue) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Weekly Progress")
                    .font(AppTypography.headline)
                    .foregroundStyle(.white)
                
                HStack(spacing: 24) {
                    ProgressRing(progress: 0.85, gradient: DomainType.fitness.gradient)
                        .frame(width: 60, height: 60)
                    
                    ProgressRing(progress: 0.65, gradient: DomainType.creative.gradient)
                        .frame(width: 60, height: 60)
                    
                    ProgressRing(progress: 0.92, gradient: DomainType.academic.gradient)
                        .frame(width: 60, height: 60)
                    
                    Spacer()
                }
            }
        }
    }
    
    // MARK: - Domain Section
    
    // MARK: - Radar Chart Section
    
    private var radarChartSection: some View {
        GlassCard(tint: .purple.opacity(0.3)) {
            VStack(spacing: 20) {
                Text("Life Balance Radar")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                RadarChartView(
                    dataPoints: [
                        RadarDataPoint(
                            label: "Career",
                            value: 0.85,
                            color: AppColors.careerAccent
                        ),
                        RadarDataPoint(
                            label: "Health",
                            value: 0.65,
                            color: AppColors.healthAccent
                        ),
                        RadarDataPoint(
                            label: "Learning",
                            value: 0.78,
                            color: AppColors.academicAccent
                        ),
                        RadarDataPoint(
                            label: "Creative",
                            value: 0.45,
                            color: AppColors.creativeAccent
                        ),
                        RadarDataPoint(
                            label: "Mastery",
                            value: 0.55,
                            color: AppColors.masteryAccent
                        )
                    ],
                    size: 300
                )
                
                Text("Your multi-dimensional life overview")
                    .font(AppTypography.caption)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    private var domainSection: some View {
        GlassCard(tint: .white) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Your Domains")
                    .font(AppTypography.headline)
                    .foregroundStyle(.white)
                
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    DomainBadge(type: .career, name: "Work")
                    DomainBadge(type: .academic, name: "OMSCS")
                    DomainBadge(type: .fitness, name: "Gym")
                    DomainBadge(type: .creative, name: "Film")
                    DomainBadge(type: .mastery, name: "Piano")
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
