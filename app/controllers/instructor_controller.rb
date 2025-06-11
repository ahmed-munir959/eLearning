# app/controllers/instructor_controller.rb
class InstructorController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_instructor!

  def dashboard
    @courses = current_user.courses.includes(:sections, :enrollments)
    @total_students = Enrollment.joins(:course)
                               .where(courses: { instructor: current_user })
                               .distinct
                               .count
    @total_enrollments = Enrollment.joins(:course)
                                  .where(courses: { instructor: current_user })
                                  .count
    @recent_enrollments = Enrollment.joins(:course)
                                   .where(courses: { instructor: current_user })
                                   .includes(:student, :course)
                                   .order(created_at: :desc)
                                   .limit(5)
  end

  def analytics
    @courses = current_user.courses.includes(:enrollments, :sections)
    @total_revenue = 0 # This would be calculated based on your pricing model
    @completion_rates = calculate_completion_rates
    @average_completion = calculate_average_completion
  end

  private

  def calculate_average_completion
    courses_with_enrollments = current_user.courses.joins(:enrollments).distinct
    return 0 if courses_with_enrollments.empty?
    
    total_progress = 0
    total_enrollments = 0
    
    courses_with_enrollments.each do |course|
      course.enrollments.includes(:video_progresses).each do |enrollment|
        total_progress += enrollment.progress_percentage
        total_enrollments += 1
      end
    end
    
    return 0 if total_enrollments == 0
    (total_progress / total_enrollments).round(1)
  end

  def ensure_instructor!
    unless current_user.instructor?
      redirect_to root_path, alert: 'Access denied. Instructor privileges required.'
    end
  end


  def calculate_completion_rates
    rates = {}
    current_user.courses.each do |course|
      enrollments = course.enrollments.includes(:video_progresses)
      
      if enrollments.any?
        total_progress = enrollments.sum(&:progress_percentage)
        rates[course.id] = (total_progress / enrollments.count).round(2)
      else
        rates[course.id] = 0
      end
    end
    rates
  end
end