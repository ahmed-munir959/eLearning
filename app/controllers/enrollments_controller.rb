# app/controllers/enrollments_controller.rb
class EnrollmentsController < ApplicationController
  before_action :set_course, except: [:index]
  before_action :set_enrollment, only: [:show, :destroy, :mark_complete]
  before_action :ensure_authorized_for_enrollment!, only: [:show, :destroy, :mark_complete]

  # GET /courses/:course_id/enrollments (Instructor view)
  # GET /enrollments (Student view)
  def index
    if params[:course_id].present?
      # Instructor viewing enrollments for their course
      @course = Course.find(params[:course_id])
      ensure_course_owner!(@course)
      
      @enrollments = @course.enrollments.includes(:student, :video_progresses, :quiz_attempts)
                            .order(created_at: :desc)
      
      # Statistics for instructor
      @enrollment_stats = {
        total_enrollments: @enrollments.count,
        active_enrollments: @enrollments.active.count,
        completed_enrollments: @enrollments.completed.count,
        dropped_enrollments: @enrollments.dropped.count,
        average_progress: calculate_average_progress(@enrollments)
      }
      
      render 'instructor_index'
    else
      # Student viewing their own enrollments
      ensure_student!
      @enrollments = current_user.enrollments.includes(:course, :video_progresses, :quiz_attempts)
                                .order(created_at: :desc)
      
      # Separate by status for better organization
      @active_enrollments = @enrollments.active
      @completed_enrollments = @enrollments.completed
      @dropped_enrollments = @enrollments.dropped
      
      render 'student_index'
    end
  end

  # GET /courses/:course_id/enrollments/:id
  def show
    if current_user.instructor?
      # Instructor viewing student's enrollment details
      @student = @enrollment.student
      @course_progress = {
        videos_completed: @enrollment.videos_completed_count,
        total_videos: @course.total_videos_count,
        quizzes_attempted: @enrollment.quizzes_attempted_count,
        total_quizzes: @course.total_quizzes_count,
        progress_percentage: @enrollment.progress_percentage
      }
      
      # Detailed progress by section
      @section_progress = @course.sections.includes(:videos, :quizzes).map do |section|
        {
          section: section,
          videos_completed: section.videos.joins(:video_progresses)
                                  .where(video_progresses: { enrollment: @enrollment, completed: true })
                                  .count,
          total_videos: section.videos.count,
          quizzes_attempted: section.quizzes.joins(:quiz_attempts)
                                   .where(quiz_attempts: { enrollment: @enrollment, attempted: true })
                                   .count,
          total_quizzes: section.quizzes.count
        }
      end
      
      render 'instructor_show'
    else
      # Student viewing their own enrollment
      @sections = @course.sections.includes(:videos, :quizzes).ordered
      @video_progresses = @enrollment.video_progresses.includes(:video).index_by(&:video_id)
      @quiz_attempts = @enrollment.quiz_attempts.includes(:quiz).group_by(&:quiz_id)
      
      # Next recommended content
      @next_video = find_next_incomplete_video
      @next_quiz = find_next_incomplete_quiz
      
      render 'student_show'
    end
  end

  # DELETE /courses/:course_id/enrollments/:id
  def destroy
    if current_user.instructor?
      # Instructor removing a student from course
      @student = @enrollment.student
      @enrollment.destroy
      redirect_to course_enrollments_path(@course), 
                  success: "#{@student.full_name} has been removed from the course."
    else
      # Student dropping out of course
      @enrollment.update!(status: 'dropped')
      redirect_to enrollments_path, 
                  success: "You have successfully dropped out of #{@course.title}."
    end
  end

  # PATCH /courses/:course_id/enrollments/:id/mark_complete
  def mark_complete
    unless current_user.instructor?
      redirect_to [@course, @enrollment], error: 'Only instructors can manually mark enrollments as complete.'
      return
    end

    if @enrollment.mark_as_completed!
      redirect_to [@course, @enrollment], success: 'Enrollment marked as completed.'
    else
      redirect_to [@course, @enrollment], error: 'Failed to mark enrollment as completed.'
    end
  end

  # GET /courses/:course_id/enrollments/:id/certificate (Future feature)
  def certificate
    ensure_student!
    
    unless @enrollment.completed?
      redirect_to [@course, @enrollment], error: 'You must complete the course to access your certificate.'
      return
    end
    
    # Generate certificate logic here
    # For now, just redirect with success message
    redirect_to [@course, @enrollment], success: 'Certificate feature coming soon!'
  end

  private

  def set_course
    @course = Course.find(params[:course_id]) if params[:course_id].present?
  end

  def set_enrollment
    if @course
      @enrollment = @course.enrollments.find(params[:id])
    else
      @enrollment = current_user.enrollments.find(params[:id])
      @course = @enrollment.course
    end
  end

  def ensure_authorized_for_enrollment!
    if current_user.instructor?
      # Instructor can view enrollments for their courses
      ensure_course_owner!(@course)
    else
      # Students can only view their own enrollments
      unless @enrollment.student == current_user
        redirect_to root_path, error: 'Access denied. You can only view your own enrollments.'
      end
    end
  end

  def calculate_average_progress(enrollments)
    return 0 if enrollments.empty?
    
    total_progress = enrollments.sum(&:progress_percentage)
    (total_progress / enrollments.count).round(2)
  end

  def find_next_incomplete_video
    @course.sections.ordered.each do |section|
      section.videos.ordered.each do |video|
        progress = @enrollment.video_progresses.find_by(video: video)
        return video if progress.nil? || !progress.completed?
      end
    end
    nil
  end

  def find_next_incomplete_quiz
    @course.sections.ordered.each do |section|
      section.quizzes.ordered.each do |quiz|
        attempt = @enrollment.quiz_attempts.find_by(quiz: quiz)
        return quiz if attempt.nil? || !attempt.attempted?
      end
    end
    nil
  end
end