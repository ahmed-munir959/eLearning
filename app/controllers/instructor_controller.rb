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
  end

  private

  def ensure_instructor!
    unless current_user.instructor?
      redirect_to root_path, alert: 'Access denied. Instructor privileges required.'
    end
  end

  def calculate_completion_rates
    rates = {}
    current_user.courses.each do |course|
      total_enrollments = course.enrollments.count
      completed_enrollments = course.enrollments.completed.count
      
      if total_enrollments > 0
        rates[course.id] = (completed_enrollments.to_f / total_enrollments * 100).round(2)
      else
        rates[course.id] = 0
      end
    end
    rates
  end
end