# app/controllers/courses_controller.rb
class CoursesController < ApplicationController
  before_action :set_course, only: [:show, :edit, :update, :destroy, :publish, :unpublish, :enroll]
  before_action :ensure_instructor!, except: [:index, :show, :enroll]
  before_action :ensure_course_owner!, only: [:edit, :update, :destroy, :publish, :unpublish]
  before_action :ensure_enrolled_or_owner!, only: []

  # GET /courses
  # app/controllers/courses_controller.rb
  def index
    debug_user_enrollments if current_user.student? # Temporary debugging
    
    if current_user.instructor?
      # Instructor sees their own courses
      @courses = current_user.courses.includes(:sections, :enrollments)
    else
      # Students see published courses and their enrolled courses
      @published_courses = Course.published.includes(:instructor, :sections)
      @enrolled_courses = current_user.enrolled_courses.includes(:instructor, :sections)
      @available_courses = @published_courses.reject { |course| current_user.enrolled_in?(course) }
      
      # Set @courses to nil for student view since we use separate variables
      @courses = nil
    end
  end

  # GET /courses/:id
  def show
    debug_enrollment_status
    if current_user.instructor?
      # Instructor view - show course management interface
      @sections = @course.sections.includes(:videos, :quizzes).ordered
      @total_students = @course.enrollment_count
      @course_stats = {
        total_videos: @course.total_videos_count,
        total_quizzes: @course.total_quizzes_count,
        total_sections: @sections.count
      }
    else
      # Student view - show course content and progress
      # Reload associations to get fresh enrollment data
      current_user.reload
      @enrollment = Enrollment.find_by(student_id: current_user.id, course_id: @course.id)
      @sections = @course.sections.includes(:videos, :quizzes).ordered
      @progress = @enrollment&.progress_percentage || 0
      @completed_videos = @enrollment&.videos_completed_count || 0
      @attempted_quizzes = @enrollment&.quizzes_attempted_count || 0
      # Debug information (remove in production)
      Rails.logger.info "User #{current_user.id} accessing course #{@course.id}"
      Rails.logger.info "Enrollment found: #{@enrollment.present?}"
      Rails.logger.info "Sections count: #{@sections.count}"
    end
  end

  # GET /courses/new
  def new
    @course = current_user.courses.build
  end

  # POST /courses
  def create
    @course = current_user.courses.build(course_params)
    @course.status = 'draft' # New courses start as draft

    if @course.save
      redirect_to @course, notice: 'Course was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  # GET /courses/:id/edit
  def edit
  end

  # PATCH/PUT /courses/:id
  def update
    if @course.update(course_params)
      redirect_to @course, notice: 'Course was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /courses/:id
  def destroy
    if @course.enrollments.any?
      redirect_to @course, alert: 'Cannot delete course with enrolled students.'
    else
      @course.destroy
      redirect_to courses_path, notice: 'Course was successfully deleted.'
    end
  end

  # POST /courses/:id/enroll
  def enroll
    Rails.logger.info "=== ENROLL ACTION DEBUG START ==="
    Rails.logger.info "Current user: #{current_user.id} (#{current_user.role})"
    Rails.logger.info "Course: #{@course.id} (#{@course.title})"
    Rails.logger.info "Course status: #{@course.status}"

    unless current_user.student?
      Rails.logger.info "REDIRECT: User is not a student"
      redirect_to courses_path, alert: 'Only students can enroll in courses.'
      return
    end

    if current_user.enrolled_in?(@course)
      Rails.logger.info "REDIRECT: User already enrolled"
      redirect_to courses_path, notice: 'You are already enrolled in this course.'
      return
    end

    Rails.logger.info "Creating new enrollment..."
    @enrollment = Enrollment.new(student: current_user, course: @course)
    Rails.logger.info "Enrollment valid?: #{@enrollment.valid?}"
    Rails.logger.info "Enrollment status: #{@enrollment.status}"

    unless @enrollment.valid?
      Rails.logger.info "Enrollment validation errors: #{@enrollment.errors.full_messages}"
    end

    if @enrollment.save
      Rails.logger.info "SUCCESS: Enrollment saved with ID: #{@enrollment.id}"
    
      # Clear any cached associations
      current_user.enrolled_courses.reset
      current_user.enrollments.reset
    
      Rails.logger.info "After save - enrolled_in? check: #{current_user.enrolled_in?(@course)}"
    
      redirect_to courses_path, notice: 'Successfully enrolled in the course!'
    else
      Rails.logger.info "FAILED: Enrollment save failed"
      Rails.logger.info "Save errors: #{@enrollment.errors.full_messages}"
      error_messages = @enrollment.errors.full_messages.join(', ')
      redirect_to courses_path, alert: "Failed to enroll in the course: #{error_messages}"
    end

    Rails.logger.info "=== ENROLL ACTION DEBUG END ==="
  end

  # PATCH /courses/:id/publish
  def publish
    if @course.sections.empty?
      redirect_to @course, alert: 'Cannot publish course without sections.'
      return
    end

    if @course.update(status: 'published')
      redirect_to @course, notice: 'Course has been published and is now available to students.'
    else
      redirect_to @course, alert: 'Failed to publish course.'
    end
  end

  # PATCH /courses/:id/unpublish
  def unpublish
    if @course.update(status: 'draft')
      redirect_to @course, notice: 'Course has been unpublished.'
    else
      redirect_to @course, alert: 'Failed to unpublish course.'
    end
  end

  private

  # Add this method temporarily for debugging
  def debug_enrollment_status
    Rails.logger.info "=== ENROLLMENT DEBUG ==="
    Rails.logger.info "User ID: #{current_user.id}"
    Rails.logger.info "Course ID: #{@course.id}"
    Rails.logger.info "Direct query: #{Enrollment.where(student_id: current_user.id, course_id: @course.id).count}"
    Rails.logger.info "Association query: #{current_user.enrollments.where(course: @course).count}"
    Rails.logger.info "enrolled_in? method: #{current_user.enrolled_in?(@course)}"
    Rails.logger.info "can_access_course? method: #{current_user.can_access_course?(@course)}"
    Rails.logger.info "========================="
  end

  # Add this as a temporary debugging method
  def debug_user_enrollments
    Rails.logger.info "=== USER ENROLLMENTS DEBUG ==="
    Rails.logger.info "User ID: #{current_user.id}"
    Rails.logger.info "User Role: #{current_user.role}"
    Rails.logger.info "Total Enrollments: #{current_user.enrollments.count}"
    Rails.logger.info "Enrolled Course IDs: #{current_user.enrolled_courses.pluck(:id)}"
    Rails.logger.info "All Enrollments: #{Enrollment.where(student: current_user).pluck(:course_id)}"
    Rails.logger.info "========================="
  end

  def set_course
    @course = Course.find(params[:id])
  end

  def ensure_course_owner!
    super(@course)
  end

  def ensure_enrolled_or_owner!
    super(@course)
  end

  def course_params
    params.require(:course).permit(:title, :description, :course_image, :status)
  end
end
