# app/controllers/quiz_attempts_controller.rb
class QuizAttemptsController < ApplicationController
  before_action :set_course_section_and_quiz
  before_action :set_quiz_attempt, only: [:show, :create, :update, :destroy]
  before_action :ensure_student_access!, except: [:index] # Instructors can view index
  before_action :ensure_enrollment!, except: [:index]
  before_action :ensure_attempt_owner!, only: [:show, :update]

  # GET /courses/:course_id/sections/:section_id/quizzes/:quiz_id/quiz_attempts
  def index
    if current_user.instructor? && current_user == @course.instructor
      # Instructor view - see all attempts for this quiz
      @quiz_attempts = @quiz.quiz_attempts.includes(:student, :enrollment)
                            .order(created_at: :desc)
                            .page(params[:page])
      
      @stats = {
        total_attempts: @quiz_attempts.count,
        attempted_submissions: @quiz_attempts.where(attempted: true).count,
        successful_submissions: @quiz_attempts.where(attempted: true, execution_error: nil).count,
        unique_students: @quiz_attempts.select(:student_id).distinct.count
      }
    else
      # Student view - see only their attempts
      @enrollment = find_enrollment(@course)
      @quiz_attempts = @quiz.quiz_attempts.where(
        student: current_user,
        enrollment: @enrollment
      ).order(created_at: :desc)
    end
  end

  # GET /courses/:course_id/sections/:section_id/quizzes/:quiz_id/quiz_attempts/:id
  def show
    # Code execution interface for students
    # Result viewing for both students and instructors
    
    if @quiz_attempt.attempted?
      # Show results
      @execution_result = {
        output: @quiz_attempt.execution_output,
        error: @quiz_attempt.execution_error,
        submitted_code: @quiz_attempt.submitted_code,
        attempted_at: @quiz_attempt.attempted_at
      }
      @show_results = true
    else
      # Show code editor interface
      @show_editor = true
      @quiz_attempt.submitted_code ||= generate_code_template
    end
  end

  # POST /courses/:course_id/sections/:section_id/quizzes/:quiz_id/quiz_attempts
  def create
    @enrollment = find_enrollment(@course)
    
    # Check if student can attempt this quiz
    unless can_create_new_attempt?
      redirect_to [@course, @section, @quiz], 
                  error: 'You cannot create a new attempt for this quiz.'
      return
    end

    @quiz_attempt = @quiz.quiz_attempts.build(
      student: current_user,
      enrollment: @enrollment,
      attempted: false
    )

    if @quiz_attempt.save
      redirect_to [@course, @section, @quiz, @quiz_attempt], 
                  success: 'Quiz attempt created. You can now submit your code.'
    else
      redirect_to [@course, @section, @quiz], 
                  error: 'Failed to create quiz attempt.'
    end
  end

  # PATCH/PUT /courses/:course_id/sections/:section_id/quizzes/:quiz_id/quiz_attempts/:id
  def update
    if @quiz_attempt.attempted?
      redirect_to [@course, @section, @quiz, @quiz_attempt], 
                  error: 'Cannot modify a submitted attempt.'
      return
    end

    submitted_code = quiz_attempt_params[:submitted_code]
    
    if submitted_code.present?
      # Execute the code and save results
      execution_result = execute_code(submitted_code)
      
      @quiz_attempt.assign_attributes(
        submitted_code: submitted_code,
        attempted: true,
        attempted_at: Time.current,
        execution_output: execution_result[:output],
        execution_error: execution_result[:error]
      )

      if @quiz_attempt.save
        # Check if this completes any course requirements
        check_course_completion_status
        
        redirect_to [@course, @section, @quiz, @quiz_attempt], 
                    success: 'Code submitted successfully!'
      else
        render :show, status: :unprocessable_entity
      end
    else
      # Just save the code without executing (draft save)
      if @quiz_attempt.update(submitted_code: submitted_code)
        redirect_to [@course, @section, @quiz, @quiz_attempt], 
                    info: 'Code saved as draft.'
      else
        render :show, status: :unprocessable_entity
      end
    end
  end

  # DELETE /courses/:course_id/sections/:section_id/quizzes/:quiz_id/quiz_attempts/:id
  def destroy
    if @quiz_attempt.attempted?
      redirect_to [@course, @section, @quiz], 
                  error: 'Cannot delete a submitted attempt.'
    else
      @quiz_attempt.destroy
      redirect_to [@course, @section, @quiz], 
                  success: 'Draft attempt deleted.'
    end
  end

  private

  def set_course_section_and_quiz
    @course = Course.find(params[:course_id])
    @section = @course.sections.find(params[:section_id])
    @quiz = @section.quizzes.find(params[:quiz_id])
  end

  def set_quiz_attempt
    if params[:id]
      @quiz_attempt = @quiz.quiz_attempts.find(params[:id])
    end
  end

  def ensure_student_access!
    if action_name == 'index' && current_user.instructor?
      # Allow instructors to view index if they own the course
      ensure_course_owner!(@course)
    else
      # Other actions require student role
      unless current_user.student?
        redirect_to root_path, error: 'Access denied. Student privileges required.'
      end
    end
  end

  def ensure_enrollment!
    @enrollment = find_enrollment(@course)
    unless @enrollment
      redirect_to @course, error: 'You must be enrolled in this course.'
    end
  end

  def ensure_attempt_owner!
    unless @quiz_attempt.student == current_user || 
           (current_user.instructor? && @course.instructor == current_user)
      redirect_to [@course, @section, @quiz], error: 'Access denied.'
    end
  end

  def can_create_new_attempt?
    # Check if student already has an attempt for this quiz
    existing_attempt = @quiz.quiz_attempts.find_by(
      student: current_user,
      enrollment: @enrollment
    )
    
    # For now, allow only one attempt per quiz
    # You can modify this logic based on your business requirements
    existing_attempt.nil?
  end

  def quiz_attempt_params
    params.require(:quiz_attempt).permit(:submitted_code)
  end

  def execute_code(code)
    # Delegate to model method for consistency
    execution_result = execute_user_code(code)
    {
      output: execution_result[:output],
      error: execution_result[:error]
    }
  end
  
  # Move the actual execution logic to a service or model method
  
  
  def execute_user_code(code)
    # This is a placeholder for code execution
    begin
      if code.include?('def') && code.include?('return')
        {
          output: "Code executed successfully!\nSample output based on your logic.",
          error: nil
        }
      elsif code.strip.empty?
        {
          output: nil,
          error: "No code provided"
        }
      else
        {
          output: "Code structure incomplete.",
          error: "Missing function definition or return statement"
        }
      end
    rescue => e
      {
        output: nil,
        error: "Execution error: #{e.message}"
      }
    end
  end

  def generate_code_template
    # Generate a basic code template based on the quiz
    <<~CODE
      # #{@quiz.title}
      # #{@quiz.description}
      #
      # Problem: #{@quiz.problem_statement}
      #
      # Sample Input: #{@quiz.sample_input}
      # Expected Output: #{@quiz.sample_output}

      def solution():
          # Write your code here
          pass

      # Test your solution
      if __name__ == "__main__":
          result = solution()
          print(result)
    CODE
  end

  def check_course_completion_status
    # Check if student has completed all requirements for course completion
    return unless @enrollment

    total_videos = @course.total_videos_count
    completed_videos = @enrollment.videos_completed_count
    
    total_quizzes = @course.total_quizzes_count
    attempted_quizzes = @enrollment.quizzes_attempted_count

    # Simple completion logic: all videos watched and all quizzes attempted
    if completed_videos >= total_videos && attempted_quizzes >= total_quizzes
      if @enrollment.active?
        @enrollment.mark_as_completed!
        flash[:success] = "Congratulations! You have completed the course: #{@course.title}"
      end
    end
  end
end