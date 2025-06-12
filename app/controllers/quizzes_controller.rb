# app/controllers/quizzes_controller.rb
class QuizzesController < ApplicationController
  before_action :set_course_and_section
  before_action :set_quiz, only: [:show, :edit, :update, :destroy, :attempt, :results]
  before_action :ensure_instructor!, except: [:show, :attempt, :results]
  # UPDATED: Changed method calls to use the proper ApplicationController methods
  before_action :ensure_course_owner!, except: [:show, :attempt, :results]
  before_action :ensure_enrolled_or_owner!, only: [:show, :attempt, :results]
  before_action :set_enrollment, only: [:show, :attempt, :results], if: -> { current_user&.student? }

  # GET /courses/:course_id/sections/:section_id/quizzes
  def index
    @quizzes = @section.quizzes.ordered
    
    if current_user.instructor?
      # Instructor view with statistics
      @quiz_stats = @quizzes.map do |quiz|
        {
          quiz: quiz,
          total_attempts: quiz.attempts_count,
          success_rate: quiz.success_rate,
          students_attempted: quiz.students_who_attempted.count
        }
      end
    else
      # Student view with their progress
      @quiz_attempts = @enrollment&.quiz_attempts&.includes(:quiz)&.where(quiz: @quizzes) || []
      @attempts_by_quiz = @quiz_attempts.group_by(&:quiz_id)
    end
  end

  # GET /courses/:course_id/sections/:section_id/quizzes/:id
  def show
    if current_user.instructor?
      # Instructor view - show quiz details and student attempts
      @quiz_attempts = @quiz.quiz_attempts.includes(:student, :enrollment)
                            .order(created_at: :desc)
      @attempt_stats = calculate_attempt_stats(@quiz_attempts)
    else
      # Student view - show quiz and their attempts
      @user_attempts = @quiz.quiz_attempts.where(student: current_user, enrollment: @enrollment)
                            .order(created_at: :desc)
      @latest_attempt = @user_attempts.first
      @can_attempt = can_student_attempt_quiz?
      @prerequisite_check = check_quiz_prerequisites
    end
  end

  # GET /courses/:course_id/sections/:section_id/quizzes/new
  def new
    @quiz = @section.quizzes.build
    # Set default position for quiz ordering within section
    @quiz.position = (@section.quizzes.maximum(:position) || 0) + 1
    # Set default position_after_video
    @quiz.position_after_video = (@section.quizzes.maximum(:position_after_video) || 0) + 1
  end

  # POST /courses/:course_id/sections/:section_id/quizzes
  def create
    @quiz = @section.quizzes.build(quiz_params)
    
    # Set position if not provided
    if @quiz.position.blank?
      @quiz.position = (@section.quizzes.maximum(:position) || 0) + 1
    end

    if @quiz.save
      redirect_to [@course, @section, @quiz], flash: { success: 'Quiz was successfully created.' }
    else
      render :new, status: :unprocessable_entity
    end
  end

  # GET /courses/:course_id/sections/:section_id/quizzes/:id/edit
  def edit
  end

  # PATCH/PUT /courses/:course_id/sections/:section_id/quizzes/:id
  def update
    if @quiz.update(quiz_params)
      redirect_to [@course, @section, @quiz], flash: { success: 'Quiz was successfully updated.' }
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /courses/:course_id/sections/:section_id/quizzes/:id
  def destroy
    if @quiz.quiz_attempts.where(attempted: true).any?
      redirect_to [@course, @section, @quiz], 
                  flash: { error: 'Cannot delete quiz with student attempts.' }
    else
      @quiz.destroy
      redirect_to [@course, @section], flash: { success: 'Quiz was successfully deleted.' }
    end
  end

  # POST /courses/:course_id/sections/:section_id/quizzes/:id/attempt
  def attempt
    return redirect_to_enrollment_required unless current_user.student?
  
    prerequisite_check = check_quiz_prerequisites
    unless prerequisite_check[:can_attempt]
      redirect_to [@course, @section, @quiz], 
                  flash: { error: prerequisite_check[:message] }
      return
    end
  
    # Find or create quiz attempt
    @quiz_attempt = @quiz.quiz_attempts.find_or_initialize_by(
      student: current_user,
      enrollment: @enrollment
    )
  
    if @quiz_attempt.persisted? && @quiz_attempt.attempted?
      redirect_to [@course, @section, @quiz], 
                  flash: { warning: 'You have already attempted this quiz.' }
    else
      # Initialize new attempt if needed
      @quiz_attempt.save! unless @quiz_attempt.persisted?
      redirect_to [@course, @section, @quiz, @quiz_attempt]
    end
  rescue ActiveRecord::RecordInvalid => e
    redirect_to [@course, @section, @quiz], 
                flash: { error: "Unable to create quiz attempt: #{e.message}" }
  end

  # GET /courses/:course_id/sections/:section_id/quizzes/:id/results
  def results
    if current_user.instructor?
      # Show all student results
      @quiz_attempts = @quiz.quiz_attempts.includes(:student, :enrollment)
                            .where(attempted: true)
                            .order(created_at: :desc)
      @summary_stats = {
        total_attempts: @quiz_attempts.count,
        successful_attempts: @quiz_attempts.where(execution_error: nil).count,
        average_success_rate: @quiz.success_rate,
        unique_students: @quiz_attempts.select(:student_id).distinct.count
      }
    else
      # Show student's own results
      @quiz_attempts = @quiz.quiz_attempts.where(
        student: current_user, 
        enrollment: @enrollment,
        attempted: true
      ).order(created_at: :desc)
      
      @latest_attempt = @quiz_attempts.first
    end
  end

  private

  def set_course_and_section
    begin
      @course = Course.find(params[:course_id])
      @section = @course.sections.find(params[:section_id])
    rescue ActiveRecord::RecordNotFound
      redirect_to root_path, flash: { error: 'Course or section not found.' }
    end
  end

  def set_quiz
    begin
      @quiz = @section.quizzes.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to [@course, @section], flash: { error: 'Quiz not found.' }
    end
  end

  def set_enrollment
    @enrollment = find_enrollment(@course)
    redirect_to_enrollment_required unless @enrollment
  end

  # UPDATED: Now calls the proper ApplicationController method with @course parameter
  def ensure_course_owner!
    super(@course)
  end

  # UPDATED: Now calls the proper ApplicationController method with @course parameter  
  def ensure_enrolled_or_owner!
    super(@course)
  end

  def quiz_params
    params.require(:quiz).permit(:title, :description, :problem_statement, 
                                 :sample_input, :sample_output, :position_after_video, :position, :constraints)
  end

  def can_student_attempt_quiz?
    return false unless current_user.student?
    return false unless @enrollment

    # Check if student has already attempted
    existing_attempt = @quiz.quiz_attempts.find_by(
      student: current_user, 
      enrollment: @enrollment,
      attempted: true
    )
    return false if existing_attempt

    # Check if prerequisites are met (videos before this quiz)
    check_quiz_prerequisites[:can_attempt]
  end

  def check_quiz_prerequisites
    return { can_attempt: false, message: 'Not enrolled' } unless @enrollment

    # Get videos that should be completed before this quiz
    required_videos = @section.videos.where('position <= ?', @quiz.position_after_video)
    
    if required_videos.any?
      completed_videos = @enrollment.video_progresses
                                   .where(video: required_videos, completed: true)
      
      missing_count = required_videos.count - completed_videos.count
      
      if missing_count > 0
        {
          can_attempt: false,
          message: "Complete #{missing_count} more video(s) before attempting this quiz",
          required_videos: required_videos,
          completed_videos: completed_videos
        }
      else
        { can_attempt: true, message: 'All prerequisites completed' }
      end
    else
      { can_attempt: true, message: 'No prerequisites required' }
    end
  end

  def calculate_attempt_stats(attempts)
    return {} if attempts.empty?

    attempted_submissions = attempts.where(attempted: true)
    
    {
      total_attempts: attempted_submissions.count,
      successful_attempts: attempted_submissions.where(execution_error: nil).count,
      failed_attempts: attempted_submissions.where.not(execution_error: nil).count,
      success_rate: attempted_submissions.any? ? 
        (attempted_submissions.where(execution_error: nil).count.to_f / attempted_submissions.count * 100).round(2) : 0,
      unique_students: attempted_submissions.select(:student_id).distinct.count,
      avg_attempts_per_student: attempted_submissions.any? ? 
        (attempted_submissions.count.to_f / attempted_submissions.select(:student_id).distinct.count).round(2) : 0
    }
  end

  def redirect_to_enrollment_required
    redirect_to @course, flash: { error: 'You must be enrolled in this course to access quizzes.' }
  end
end