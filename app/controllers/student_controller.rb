# app/controllers/student_controller.rb
class StudentController < ApplicationController
  before_action :ensure_student!

  def dashboard
    @enrolled_courses = current_user.enrollments
                                   .active
                                   .includes(:course)
                                   .limit(6)
    @completed_courses = current_user.enrollments
                                    .completed
                                    .includes(:course)
                                    .limit(4)
    @progress_stats = calculate_progress_stats
    @recent_activity = get_recent_activity
  end

  def progress
    @enrollments = current_user.enrollments
                              .includes(:course, :video_progresses, :quiz_attempts)
                              .order(created_at: :desc)
  end

  private

  def calculate_progress_stats
    enrollments = current_user.enrollments.active.includes(:course)
    
    total_courses = enrollments.count
    total_videos_watched = current_user.video_progresses.where(completed: true).count
    total_quizzes_attempted = current_user.quiz_attempts.where(attempted: true).count
    
    average_progress = if enrollments.any?
      enrollments.sum(&:progress_percentage) / enrollments.count
    else
      0
    end

    {
      total_courses: total_courses,
      total_videos_watched: total_videos_watched,
      total_quizzes_attempted: total_quizzes_attempted,
      average_progress: average_progress.round(1)
    }
  end

  def get_recent_activity
    activities = []
    
    # Recent video completions
    recent_videos = current_user.video_progresses
                               .where(completed: true)
                               .where('updated_at > ?', 7.days.ago)
                               .includes(video: { section: :course })
                               .limit(5)
    
    recent_videos.find_each do |progress|
      activities << {
        type: 'video_completion',
        title: 'Completed Video',
        description: "#{progress.video.title} in #{progress.video.section.course.title}",
        date: progress.updated_at
      }
    end
    
    # Recent quiz attempts
    recent_quizzes = current_user.quiz_attempts
                                .where(attempted: true)
                                .where('created_at > ?', 7.days.ago)
                                .includes(quiz: { section: :course })
                                .limit(5)
    
    recent_quizzes.find_each do |attempt|
      activities << {
        type: 'quiz_attempt',
        title: 'Attempted Quiz',
        description: "#{attempt.quiz.title} in #{attempt.quiz.section.course.title}",
        date: attempt.created_at
      }
    end
    
    activities.sort_by { |a| a[:date] }.reverse.first(10)
  end
end