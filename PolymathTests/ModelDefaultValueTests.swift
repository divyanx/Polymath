import Foundation
import Testing
@testable import Polymath

struct ModelDefaultValueTests {
    @Test func habitNumericDefaults() {
        let habit = Habit(name: "Test")
        habit._currentStreak = nil
        habit._bestStreak = nil
        #expect(habit.currentStreak == 0)
        #expect(habit.bestStreak == 0)
    }

    @Test func habitDatesDefaultWhenNil() {
        let habit = Habit(name: "Test")
        #expect(habit.createdAt <= Date())
        #expect(habit.updatedAt <= Date())
    }

    @Test func projectTaskDatesDefaultWhenNil() {
        let task = ProjectTask(title: "Test")
        #expect(task.createdAt <= Date())
        #expect(task.updatedAt <= Date())
    }

    @Test func projectDatesDefaultWhenNil() {
        let project = Project(title: "Test")
        #expect(project.createdAt <= Date())
        #expect(project.updatedAt <= Date())
    }

    @Test func domainDefaults() {
        let domain = Domain(name: "Test", type: .custom)
        #expect(domain.sortOrder == 0)
        #expect(domain.createdAt <= Date())
        #expect(domain.updatedAt <= Date())
    }

    @Test func domainMetricDefaults() {
        let entry = DomainMetricEntry(value: 1)
        entry._value = nil
        entry._date = nil
        entry._createdAt = nil
        #expect(entry.value == 0)
        #expect(entry.date <= Date())
        #expect(entry.createdAt <= Date())
    }

    @Test func courseDefaults() {
        let course = Course(name: "Course")
        course._credits = nil
        #expect(course.credits == 3)
        #expect(course.createdAt <= Date())
        #expect(course.updatedAt <= Date())
    }

    @Test func assignmentDefaults() {
        let assignment = Assignment(title: "Assignment")
        assignment._weight = nil
        assignment._maxScore = nil
        #expect(assignment.weight == 0)
        #expect(assignment.maxScore == 100)
        #expect(assignment.createdAt <= Date())
        #expect(assignment.updatedAt <= Date())
    }

    @Test func creativeWorkDefaults() {
        let work = CreativeWork(title: "Work")
        work._rating = nil
        #expect(work.startDate <= Date())
        #expect(work.rating == 0)
        #expect(work.createdAt <= Date())
        #expect(work.updatedAt <= Date())
    }

    @Test func creativeMilestoneDefaults() {
        let milestone = CreativeMilestone(title: "Milestone")
        #expect(milestone.createdAt <= Date())
    }

    @Test func visionDefaults() {
        let vision = Vision(title: "Vision")
        vision._timeframeYears = nil
        #expect(vision.timeframeYears == 5)
        #expect(vision.createdAt <= Date())
        #expect(vision.updatedAt <= Date())
    }

    @Test func workoutDefaults() {
        let workout = Workout()
        workout._durationMinutes = nil
        workout._rating = nil
        #expect(workout.date <= Date())
        #expect(workout.durationMinutes == 60)
        #expect(workout.rating == 3)
        #expect(workout.createdAt <= Date())
    }

    @Test func exerciseDefaults() {
        let exercise = Exercise(name: "Exercise")
        exercise._order = nil
        #expect(exercise.order == 0)
        #expect(exercise.createdAt <= Date())
    }

    @Test func exerciseSetDefaults() {
        let set = ExerciseSet()
        set._setNumber = nil
        set._reps = nil
        set._weight = nil
        #expect(set.setNumber == 1)
        #expect(set.reps == 10)
        #expect(set.weight == 0)
        #expect(set.createdAt <= Date())
    }

    @Test func weightEntryDefaults() {
        let entry = WeightEntry(weight: 1)
        entry._weight = nil
        #expect(entry.weight == 0)
        #expect(entry.date <= Date())
        #expect(entry.createdAt <= Date())
    }
}
