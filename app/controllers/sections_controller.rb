# app/controllers/sections_controller.rb
class SectionsController < ApplicationController
  before_action :set_course
  before_action :set_section, only: [:show, :edit, :update, :destroy, :move_up, :move_down]
  before_action :ensure_instructor!, except: [:show]
  before_action :ensure_course_owner_for_section!, except: [:show]
  before_action :ensure_enrolled_or_owner_for_section!, only: [:show]
  before_action :set_student_data, only: [:show], if: -> { current_user&.student? }

  # GET /courses/:course_id/sections
  def index
    @sections = @course.sections.includes(:videos, :quizzes).ordered
  end

  # GET /courses/:course_id/sections/:id
  def show
    @videos = @section.videos.ordered
    @quizzes = @section.quizzes.ordered
    @section_stats = {
      videos_count: @videos.count,
      quizzes_count: @quizzes.count,
      total_duration: calculate_total_duration(@videos)
    }
    
    if current_user.student? && @enrollment
      @progress_stats = calculate_student_progress
    end
  end

  # GET /courses/:course_id/sections/new
  def new
    @section = @course.sections.build
    # Set default position as next available
    @section.position = (@course.sections.maximum(:position) || 0) + 1
  end

  # POST /courses/:course_id/sections
  def create
    @section = @course.sections.build(section_params)

    if @section.save
      redirect_to [@course, @section], flash: { success: 'Section was successfully created.' }
    else
      render :new, status: :unprocessable_entity
    end
  end

  # GET /courses/:course_id/sections/:id/edit
  def edit
  end

  # PATCH/PUT /courses/:course_id/sections/:id
  def update
    if @section.update(section_params)
      redirect_to [@course, @section], flash: { success: 'Section was successfully updated.' }
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /courses/:course_id/sections/:id
  def destroy
    if @section.videos.any? || @section.quizzes.any?
      redirect_to [@course, @section], flash: { error: 'Cannot delete section with videos or quizzes.' }
    else
      @section.destroy
      reorder_sections_after_deletion
      redirect_to course_sections_path(@course), flash: { success: 'Section was successfully deleted.' }
    end
  end

  # PATCH /courses/:course_id/sections/:id/move_up
  def move_up
    if @section.position > 1
      swap_section_positions(@section, find_section_by_position(@section.position - 1))
      redirect_to course_sections_path(@course), flash: { success: 'Section moved up.' }
    else
      redirect_to course_sections_path(@course), flash: { warning: 'Section is already at the top.' }
    end
  end

  # PATCH /courses/:course_id/sections/:id/move_down
  def move_down
    max_position = @course.sections.maximum(:position)
    if @section.position < max_position
      swap_section_positions(@section, find_section_by_position(@section.position + 1))
      redirect_to course_sections_path(@course), flash: { success: 'Section moved down.' }
    else
      redirect_to course_sections_path(@course), flash: { warning: 'Section is already at the bottom.' }
    end
  end

  private

  def set_course
    begin
      @course = Course.find(params[:course_id])
    rescue ActiveRecord::RecordNotFound
      redirect_to root_path, flash: { error: 'Course not found.' }
    end
  end

  def set_section
    begin
      @section = @course.sections.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      redirect_to course_sections_path(@course), flash: { error: 'Section not found.' }
    end
  end

  def ensure_course_owner_for_section!
    ensure_course_owner!(@course)
  end

  def ensure_enrolled_or_owner_for_section!
    ensure_enrolled_or_owner!(@course)
  end

  def set_student_data
    @enrollment = find_enrollment(@course)
    return unless @enrollment
    
    @video_progresses = @enrollment.video_progresses.includes(:video)
    @quiz_attempts = @enrollment.quiz_attempts.includes(:quiz)
  end

  def section_params
    params.require(:section).permit(:title, :description, :position)
  end

  def find_section_by_position(position)
    @course.sections.find_by(position: position)
  end

  def swap_section_positions(section1, section2)
    return unless section1 && section2
    
    Section.transaction do
      temp_position = -1
      section1_original_position = section1.position
      section2_original_position = section2.position
      
      section1.update!(position: temp_position)
      section2.update!(position: section1_original_position)
      section1.update!(position: section2_original_position)
    end
  end

  def reorder_sections_after_deletion
    # Reorder positions to fill gaps
    @course.sections.ordered.each_with_index do |section, index|
      section.update!(position: index + 1) if section.position != index + 1
    end
  end

  def calculate_total_duration(videos)
    # This is a placeholder - you'll need to implement based on how you store video duration
    # For now, return a default value
    videos.count * 10 # Assuming 10 minutes per video as default
  end

  def calculate_student_progress
    return {} unless @enrollment

    completed_videos = @video_progresses&.where(completed: true)&.count || 0
    attempted_quizzes = @quiz_attempts&.where(attempted: true)&.count || 0
    
    {
      completed_videos: completed_videos,
      total_videos: @videos.count,
      video_progress_percentage: @videos.count > 0 ? (completed_videos.to_f / @videos.count * 100).round(2) : 0,
      attempted_quizzes: attempted_quizzes,
      total_quizzes: @quizzes.count,
      quiz_progress_percentage: @quizzes.count > 0 ? (attempted_quizzes.to_f / @quizzes.count * 100).round(2) : 0
    }
  end
end