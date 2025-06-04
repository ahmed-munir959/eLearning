# app/controllers/courses_controller.rb
class CoursesController < ApplicationController
  before_action :set_course, only: [:show, :edit, :update, :destroy, :publish, :unpublish]
  before_action :ensure_instructor!, except: [:index, :show, :enroll]
  before_action :ensure_course_owner!, only: [:edit, :update, :destroy, :publish, :unpublish]
  before_action :ensure_enrolled_or_owner!, only: [:show]

  # GET /courses
  def index
    @courses = if current_user.instructor?
                 # Instructor sees their own courses
                 current_user.courses.includes(:sections, :enrollments)
               else
                 # Students see published courses and their enrolled courses
                 published_courses = Course.published.includes(:instructor, :sections)
                 enrolled_courses = current_user.enrolled_courses.includes(:instructor, :sections)
                 
                 @published_courses = published_courses
                 @enrolled_courses = enrolled_courses
                 @available_courses = published_courses - enrolled_courses
                 
                 # Return all for the view to handle
                 Course.where(id: (published_courses + enrolled_courses).map(&:id))
               end
  end

  # GET /courses/:id
  def show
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
      @enrollment = find_enrollment(@course)
      @sections = @course.sections.includes(:videos, :quizzes).ordered
      @progress = @enrollment&.progress_percentage || 0
      @completed_videos = @enrollment&.videos_completed_count || 0
      @attempted_quizzes = @enrollment&.quizzes_attempted_count || 0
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
      redirect_to @course, success: 'Course was successfully created.'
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
      redirect_to @course, success: 'Course was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /courses/:id
  def destroy
    if @course.enrollments.any?
      redirect_to @course, error: 'Cannot delete course with enrolled students.'
    else
      @course.destroy
      redirect_to courses_path, success: 'Course was successfully deleted.'
    end
  end

  # POST /courses/:id/enroll
  def enroll
    unless current_user.student?
      redirect_to courses_path, error: 'Only students can enroll in courses.'
      return
    end

    @course = Course.find(params[:id])
    
    if current_user.enrolled_in?(@course)
      redirect_to @course, warning: 'You are already enrolled in this course.'
      return
    end

    @enrollment = current_user.enrollments.build(course: @course)
    
    if @enrollment.save
      redirect_to @course, success: 'Successfully enrolled in the course!'
    else
      redirect_to courses_path, error: 'Failed to enroll in the course.'
    end
  end

  # PATCH /courses/:id/publish
  def publish
    if @course.sections.empty?
      redirect_to @course, error: 'Cannot publish course without sections.'
      return
    end

    if @course.update(status: 'published')
      redirect_to @course, success: 'Course has been published and is now available to students.'
    else
      redirect_to @course, error: 'Failed to publish course.'
    end
  end

  # PATCH /courses/:id/unpublish
  def unpublish
    if @course.update(status: 'draft')
      redirect_to @course, success: 'Course has been unpublished.'
    else
      redirect_to @course, error: 'Failed to unpublish course.'
    end
  end

  private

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