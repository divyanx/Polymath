import SwiftUI
import SwiftData

struct AcademicDashboardView: View {
    let domain: Domain
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var allCourses: [Course]
    @State private var showAddCourse = false
    @State private var selectedCourse: Course?
    
    private var courses: [Course] {
        allCourses.filter { $0.domain?.id == domain.id }
    }
    
    private var currentCourses: [Course] {
        courses.filter { !$0.isCompleted }
    }
    
    private var completedCourses: [Course] {
        courses.filter { $0.isCompleted }
    }
    
    private var cardBackground: Color {
        colorScheme == .dark ? AppColors.surface.opacity(0.22) : Color.white
    }
    
    private var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // GPA Overview
                gpaOverviewCard
                
                // Current Courses
                currentCoursesSection
                
                // Upcoming Assignments
                upcomingAssignmentsSection
                
                // Completed Courses
                if !completedCourses.isEmpty {
                    completedCoursesSection
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
        }
        .sheet(isPresented: $showAddCourse) {
            AddCourseSheet(domain: domain)
        }
        .sheet(item: $selectedCourse) { course in
            CourseDetailSheet(course: course)
        }
    }
    
    // MARK: - GPA Overview
    
    private var gpaOverviewCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack {
                Text("GPA Overview")
                    .font(AppTypography.callout).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Text(currentSemester)
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            HStack(spacing: AppSpacing.lg) {
                // Current GPA
                VStack(spacing: 4) {
                    Text(String(format: "%.2f", calculateGPA()))
                        .font(AppTypography.largeTitle)
                        .foregroundStyle(gpaColor)
                    
                    Text("Current GPA")
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textSecondary)
                }
                
                Spacer()
                
                // Stats
                VStack(alignment: .trailing, spacing: AppSpacing.xs) {
                    statRow(label: "Courses", value: "\(currentCourses.count)")
                    statRow(label: "Credits", value: "\(totalCredits)")
                    statRow(label: "Quality Pts", value: String(format: "%.1f", totalQualityPoints))
                }
            }
            
            // GPA Progress Bar - use ProgressView
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: min(calculateGPA() / 4.0, 1.0))
                    .tint(gpaColor)
                
                // Scale labels
                HStack {
                    Text("0.0")
                    Spacer()
                    Text("2.0")
                    Spacer()
                    Text("3.0")
                    Spacer()
                    Text("4.0")
                }
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    private func statRow(label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(AppTypography.caption2)
                .foregroundStyle(AppColors.textTertiary)
            
            Text(value)
                .font(AppTypography.caption).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
        }
    }
    
    // MARK: - Current Courses
    
    private var currentCoursesSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Current Courses")
                    .font(AppTypography.subheadline).fontWeight(.semibold)
                    .foregroundStyle(AppColors.textPrimary)
                
                Spacer()
                
                Button {
                    showAddCourse = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(AppTypography.headline)
                        .foregroundStyle(AppColors.academicAccent)
                }
                .buttonStyle(.plain)
            }
            
            if currentCourses.isEmpty {
                emptyCoursesView
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach(currentCourses) { course in
                        CourseRow(course: course, colorScheme: colorScheme) {
                            selectedCourse = course
                        }
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    private var emptyCoursesView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "books.vertical")
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textTertiary)
            
            Text("No courses yet")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            
            Button {
                showAddCourse = true
            } label: {
                Text("Add First Course")
                    .font(AppTypography.caption).fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppColors.academicAccent))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
    }
    
    // MARK: - Upcoming Assignments
    
    private var upcomingAssignmentsSection: some View {
        let upcomingAssignments = courses.flatMap { $0.assignments ?? [] }
            .filter { !$0.isCompleted && $0.dueDate != nil }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
            .prefix(5)
        
        return VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Upcoming Assignments")
                .font(AppTypography.subheadline).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            if upcomingAssignments.isEmpty {
                Text("No upcoming assignments")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, AppSpacing.md)
            } else {
                LazyVStack(spacing: AppSpacing.xs) {
                    ForEach(Array(upcomingAssignments)) { assignment in
                        AssignmentRow(assignment: assignment, colorScheme: colorScheme)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    // MARK: - Completed Courses
    
    private var completedCoursesSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Completed Courses")
                .font(AppTypography.subheadline).fontWeight(.semibold)
                .foregroundStyle(AppColors.textPrimary)
            
            LazyVStack(spacing: AppSpacing.sm) {
                ForEach(completedCourses) { course in
                    CourseRow(course: course, colorScheme: colorScheme) {
                        selectedCourse = course
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .fill(cardBackground)
                .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear, radius: 8, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.lg)
                .stroke(cardBorder, lineWidth: 1)
        )
    }
    
    // MARK: - Calculations
    
    private var currentSemester: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: Date())
    }
    
    private func calculateGPA() -> Double {
        let gradedCourses = courses.filter { $0.grade != .none }
        guard !gradedCourses.isEmpty else { return 0.0 }
        
        let totalQP = gradedCourses.reduce(0.0) { $0 + $1.qualityPoints }
        let totalCr = gradedCourses.reduce(0) { $0 + $1.credits }
        
        guard totalCr > 0 else { return 0.0 }
        return totalQP / Double(totalCr)
    }
    
    private var totalCredits: Int {
        currentCourses.reduce(0) { $0 + $1.credits }
    }
    
    private var totalQualityPoints: Double {
        courses.filter { $0.grade != .none }.reduce(0.0) { $0 + $1.qualityPoints }
    }
    
    private var gpaColor: Color {
        let gpa = calculateGPA()
        switch gpa {
        case 3.7...4.0: return .green
        case 3.0..<3.7: return .blue
        case 2.0..<3.0: return .yellow
        case 1.0..<2.0: return .orange
        default: return .red
        }
    }
}

// MARK: - Course Row

struct CourseRow: View {
    let course: Course
    let colorScheme: ColorScheme
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: AppSpacing.sm) {
                // Grade badge
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.academicAccent.opacity(colorScheme == .dark ? 0.15 : 0.1))
                        .frame(width: 40, height: 40)
                    
                    Text(course.grade.rawValue)
                        .font(AppTypography.footnote).fontWeight(.bold)
                        .foregroundStyle(course.grade.color)
                }
                
                // Course info
                VStack(alignment: .leading, spacing: 2) {
                    Text(course.name)
                        .font(AppTypography.footnote).fontWeight(.medium)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                    
                    HStack(spacing: 6) {
                        if !course.code.isEmpty {
                            Text(course.code)
                                .font(AppTypography.caption2)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                        
                        Text("•")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                        
                        Text("\(course.credits) credits")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Spacer()
                
                // Assignment badges
                VStack(alignment: .trailing, spacing: 2) {
                    if course.overdueAssignments > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(AppTypography.caption2)
                            Text("\(course.overdueAssignments)")
                                .font(AppTypography.caption2).fontWeight(.medium)
                        }
                        .foregroundStyle(AppColors.error)
                    }
                    
                    if course.pendingAssignments > 0 {
                        Text("\(course.pendingAssignments) pending")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .fill(colorScheme == .dark ? AppColors.surface.opacity(0.2) : Color.gray.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.md)
                    .stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.04), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Assignment Row

struct AssignmentRow: View {
    let assignment: Assignment
    let colorScheme: ColorScheme
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: assignment.type.icon)
                .font(AppTypography.caption)
                .foregroundStyle(assignment.isOverdue ? AppColors.error : AppColors.academicAccent)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(assignment.title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(1)
                
                if let course = assignment.course {
                    Text(course.name)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            Spacer()
            
            if let dueDate = assignment.dueDate {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(dueDate, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundStyle(assignment.isOverdue ? AppColors.error : AppColors.textSecondary)
                    
                    if let days = assignment.daysUntilDue {
                        Text(days == 0 ? "Today" : days == 1 ? "Tomorrow" : "\(days) days")
                            .font(AppTypography.caption2)
                            .foregroundStyle(assignment.isOverdue ? AppColors.error : AppColors.textTertiary)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.1) : Color.gray.opacity(0.04))
        )
    }
}

// MARK: - Add Course Sheet

struct AddCourseSheet: View {
    let domain: Domain
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var name = ""
    @State private var code = ""
    @State private var credits = 3
    @State private var semester = ""
    @State private var professorName = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Course Info") {
                    TextField("Course Name", text: $name)
                    TextField("Course Code (e.g., CS 6400)", text: $code)
                    Stepper("Credits: \(credits)", value: $credits, in: 1...6)
                }
                
                Section("Additional Info") {
                    TextField("Semester (e.g., Fall 2025)", text: $semester)
                    TextField("Professor Name", text: $professorName)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Course")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addCourse() }
                        .disabled(name.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 300)
    }
    
    private func addCourse() {
        let course = Course(
            name: name,
            code: code,
            credits: credits,
            semester: semester,
            professorName: professorName.isEmpty ? nil : professorName
        )
        course.domain = domain
        modelContext.insert(course)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Course Detail Sheet

struct CourseDetailSheet: View {
    let course: Course
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var selectedGrade: LetterGrade
    @State private var showAddAssignment = false
    
    init(course: Course) {
        self.course = course
        _selectedGrade = State(initialValue: course.grade)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Course header
                    courseHeader
                    
                    // Grade picker
                    gradePicker
                    
                    // Assignments
                    assignmentsSection
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle(course.name)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddAssignment = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddAssignment) {
                AddAssignmentSheet(course: course)
            }
        }
        .frame(minWidth: 400, minHeight: 500)
    }
    
    private var courseHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if !course.code.isEmpty {
                    Text(course.code)
                        .font(AppTypography.caption).fontWeight(.medium)
                        .foregroundStyle(AppColors.academicAccent)
                }
                
                Text("\(course.credits) credits • \(course.semester.isEmpty ? "Current" : course.semester)")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                
                if let professor = course.professorName {
                    Text("Prof. \(professor)")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            
            Spacer()
            
            // Current grade display
            VStack {
                Text(course.grade.rawValue)
                    .font(AppTypography.largeTitle)
                    .foregroundStyle(course.grade.color)
                
                Text("Grade")
                    .font(AppTypography.caption2)
                    .foregroundStyle(AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.md)
                .fill(colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
        )
    }
    
    private var gradePicker: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Set Grade")
                .font(AppTypography.subheadline).fontWeight(.medium)
                .foregroundStyle(AppColors.textSecondary)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                ForEach(LetterGrade.allCases.filter { $0 != .none }, id: \.self) { grade in
                    Button {
                        selectedGrade = grade
                        course.grade = grade
                        try? modelContext.save()
                    } label: {
                        Text(grade.rawValue)
                            .font(AppTypography.caption).fontWeight(.semibold)
                            .foregroundStyle(selectedGrade == grade ? .white : grade.color)
                            .frame(width: 36, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedGrade == grade ? grade.color : grade.color.opacity(0.15))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private var assignmentsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Text("Assignments")
                    .font(AppTypography.subheadline).fontWeight(.medium)
                    .foregroundStyle(AppColors.textSecondary)
                
                Spacer()
                
                Text("\((course.assignments ?? []).count) total")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textTertiary)
            }
            
            if (course.assignments ?? []).isEmpty {
                Text("No assignments yet")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.vertical, AppSpacing.md)
            } else {
                LazyVStack(spacing: AppSpacing.sm) {
                    ForEach((course.assignments ?? []).sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }) { assignment in
                        CourseAssignmentRow(assignment: assignment)
                    }
                }
            }
        }
    }
}

// MARK: - Course Assignment Row

struct CourseAssignmentRow: View {
    let assignment: Assignment
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Button {
                assignment.isCompleted.toggle()
                if assignment.isCompleted {
                    assignment.completedAt = Date()
                }
                try? modelContext.save()
            } label: {
                Image(systemName: assignment.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(AppTypography.title3)
                    .foregroundStyle(assignment.isCompleted ? AppColors.success : AppColors.textTertiary)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(assignment.title)
                    .font(AppTypography.footnote)
                    .foregroundStyle(assignment.isCompleted ? AppColors.textTertiary : AppColors.textPrimary)
                    .strikethrough(assignment.isCompleted)
                
                HStack(spacing: 8) {
                    Text(assignment.type.rawValue)
                        .font(AppTypography.caption2)
                        .foregroundStyle(AppColors.textTertiary)
                    
                    if assignment.weight > 0 {
                        Text("\(Int(assignment.weight))% weight")
                            .font(AppTypography.caption2)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }
            
            Spacer()
            
            if let dueDate = assignment.dueDate {
                Text(dueDate, style: .date)
                    .font(AppTypography.caption2)
                    .foregroundStyle(assignment.isOverdue ? AppColors.error : AppColors.textTertiary)
            }
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.sm)
                .fill(
                    assignment.isCompleted
                        ? (colorScheme == .dark ? AppColors.surface.opacity(0.12) : AppColors.surface.opacity(0.08))
                        : (colorScheme == .dark ? AppColors.surface.opacity(0.22) : AppColors.surface.opacity(0.15))
                )
        )
    }
}

// MARK: - Add Assignment Sheet

struct AddAssignmentSheet: View {
    let course: Course
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @State private var title = ""
    @State private var type: AssignmentType = .homework
    @State private var hasDueDate = true
    @State private var dueDate = Date().addingTimeInterval(7 * 24 * 60 * 60)
    @State private var weight: Double = 0
    @State private var maxScore: Double = 100
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Assignment Info") {
                    TextField("Title", text: $title)
                    
                    Picker("Type", selection: $type) {
                        ForEach(AssignmentType.allCases, id: \.self) { t in
                            Label(t.rawValue, systemImage: t.icon).tag(t)
                        }
                    }
                }
                
                Section("Due Date") {
                    Toggle("Has Due Date", isOn: $hasDueDate)
                    
                    if hasDueDate {
                        DatePicker("Due", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                
                Section("Grading") {
                    HStack {
                        Text("Weight (%)")
                        Spacer()
                        TextField("0", value: $weight, format: .number)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                    }
                    
                    HStack {
                        Text("Max Score")
                        Spacer()
                        TextField("100", value: $maxScore, format: .number)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Assignment")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { addAssignment() }
                        .disabled(title.isEmpty)
                }
            }
        }
        .frame(minWidth: 350, minHeight: 350)
    }
    
    private func addAssignment() {
        let assignment = Assignment(
            title: title,
            type: type,
            dueDate: hasDueDate ? dueDate : nil,
            weight: weight,
            maxScore: maxScore
        )
        assignment.course = course
        modelContext.insert(assignment)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    AcademicDashboardView(domain: Domain.previews.first(where: { $0.type == .academic }) ?? Domain.previews[0])
        .modelContainer(SampleDataProvider.previewContainer)
}
