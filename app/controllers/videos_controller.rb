# app/controllers/videos_controller.rb
class VideosController < ApplicationController
  before_action :authenticate_user!
  before_action :set_course_and_section
  before_action :set_video, only: [:show, :edit, :update, :destroy, :move_up, :move_down, :mark_complete]
  before_action :ensure_instructor_or_enrolled!
  before_action :ensure_instructor!, except: [:show, :mark_complete]
  before_action :ensure_course_owner_for_video!, except: [:show, :mark_complete]

  # GET /courses/:course_id/sections/:section_id/videos
  def index
    @videos = @section.videos.ordered
    
    if current_user.student?
      @enrollment = find_enrollment(@course)
      @video_progresses = @enrollment&.video_progresses&.where(video: @videos)&.index_by(&:video_id) || {}
    end
  end

  # GET /courses/:course_id/sections/:section_id/videos/:id
  def show
    if current_user.student?
      @enrollment = find_enrollment(@course)
      
      unless @enrollment
        redirect_to root_path, flash: { error: 'You must be enrolled in this course to view videos.' }
        return
      end
      
      # Check if student can access this video
      unless can_access_video?(@video)
        redirect_to [@course, @section], flash: { error: 'You must complete previous videos and quizzes to access this content.' }
        return
      end
      
      # Get or create video progress
      @video_progress = @enrollment.video_progresses.find_or_initialize_by(
        video: @video,
        student: current_user
      )
      
      # Set enrollment if not already set
      @video_progress.enrollment = @enrollment if @video_progress.enrollment_id.blank?
      @video_progress.save! if @video_progress.new_record?
      
      # Get related quizzes that appear after this video
      @quizzes_after = @section.quizzes.where('position_after_video >= ?', @video.position).ordered rescue []
      
      # Navigation
      @next_video = @video.next_video
      @previous_video = @video.previous_video
      
    else
      # Instructor view
      @video_stats = {
        total_views: @video.video_progresses.count,
        completion_rate: @video.completion_rate,
        enrolled_students: @course.enrollment_count
      }
    end
  end

  # GET /courses/:course_id/sections/:section_id/videos/new
  def new
    @video = @section.videos.build
    # Set default position as next available
    @video.position = (@section.videos.maximum(:position) || 0) + 1
  end

  # POST /courses/:course_id/sections/:section_id/videos
  def create
    clear_alternative_video_source
    @video = @section.videos.build(video_params)
  
    if @video.save
      redirect_to [@course, @section], flash: { success: 'Video was successfully created.' }
    else
      # Set default position again if validation fails
      @video.position = (@section.videos.maximum(:position) || 0) + 1
      render :new, status: :unprocessable_entity
    end
  end


  # GET /courses/:course_id/sections/:section_id/videos/:id/edit
  def edit
  end

  # PATCH/PUT /courses/:course_id/sections/:section_id/videos/:id
  def update
    clear_alternative_video_source
    if @video.update(video_params)
      redirect_to [@course, @section], flash: { success: 'Video was successfully updated.' }
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /courses/:course_id/sections/:section_id/videos/:id
  def destroy
    @video.destroy
    reorder_videos_after_deletion
    redirect_to [@course, @section], flash: { success: 'Video was successfully deleted.' }
  end

  # PATCH /courses/:course_id/sections/:section_id/videos/:id/move_up
  def move_up
    if @video.position > 1
      swap_video_positions(@video, find_video_by_position(@video.position - 1))
      redirect_to [@course, @section], flash: { success: 'Video moved up.' }
    else
      redirect_to [@course, @section], flash: { warning: 'Video is already at the top.' }
    end
  end

  # PATCH /courses/:course_id/sections/:section_id/videos/:id/move_down
  def move_down
    max_position = @section.videos.maximum(:position)
    if @video.position < max_position
      swap_video_positions(@video, find_video_by_position(@video.position + 1))
      redirect_to [@course, @section], flash: { success: 'Video moved down.' }
    else
      redirect_to [@course, @section], flash: { warning: 'Video is already at the bottom.' }
    end
  end

  # POST /courses/:course_id/sections/:section_id/videos/:id/mark_complete
  def mark_complete
    unless current_user.student?
      redirect_to [@course, @section, @video], flash: { error: 'Only students can mark videos as complete.' }
      return
    end

    @enrollment = find_enrollment(@course)
    unless @enrollment
      redirect_to [@course, @section, @video], flash: { error: 'You must be enrolled in this course to mark videos as complete.' }
      return
    end

    @video_progress = @enrollment.video_progresses.find_or_initialize_by(
      video: @video,
      student: current_user
    )
    
    # Set enrollment if not already set
    @video_progress.enrollment = @enrollment if @video_progress.enrollment_id.blank?

    begin
      @video_progress.mark_as_completed!
      # Check if this completes the entire course
      check_course_completion(@enrollment)
      
      redirect_to [@course, @section, @video], flash: { success: 'Video marked as complete!' }
    rescue => e
      Rails.logger.error "Failed to mark video as complete: #{e.message}"
      redirect_to [@course, @section, @video], flash: { error: 'Failed to mark video as complete.' }
    end
  end

  private

  def set_course_and_section
    @course = Course.find(params[:course_id])
    @section = @course.sections.find(params[:section_id])
  rescue ActiveRecord::RecordNotFound
    redirect_to courses_path, flash: { error: 'Course or section not found.' }
  end

  def set_video
    @video = @section.videos.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to [@course, @section], flash: { error: 'Video not found.' }
  end

  def ensure_instructor_or_enrolled!
    unless current_user.can_access_course?(@course)
      redirect_to root_path, flash: { error: 'Access denied. You must be enrolled in this course or be the instructor.' }
    end
  end

  def ensure_instructor!
    unless current_user.instructor?
      redirect_to root_path, flash: { error: 'Access denied. Only instructors can perform this action.' }
    end
  end

  def ensure_course_owner!
    if current_user.instructor?
      unless @course.instructor == current_user
        redirect_to courses_path, flash: { error: 'Access denied. You can only manage your own courses.' }
        return
      end
    end
  end

  def ensure_course_owner_for_video!
    ensure_course_owner!
  end

  def find_enrollment(course)
    current_user.enrollments.find_by(course: course)
  end

  def video_params
    params.require(:video).permit(:title, :description, :video_file_path, :position, :video_file)
  end

  # Add this new method after video_params
  def clear_alternative_video_source
    # If uploading file, clear URL. If providing URL, clear file
    if params[:video][:video_file].present?
      params[:video][:video_file_path] = nil
    elsif params[:video][:video_file_path].present?
      params[:video][:video_file] = nil
    end
  end

  def find_video_by_position(position)
    @section.videos.find_by(position: position)
  end

  def swap_video_positions(video1, video2)
    return unless video1 && video2
    
    Video.transaction do
      temp_position = -1
      pos1, pos2 = video1.position, video2.position
      video1.update!(position: temp_position)
      video2.update!(position: pos1)
      video1.update!(position: pos2)
    end
  end

  def reorder_videos_after_deletion
    @section.videos.ordered.each_with_index do |video, index|
      video.update!(position: index + 1) if video.position != index + 1
    end
  end

  def can_access_video?(video)
    return true if current_user.instructor?
    
    enrollment = find_enrollment(@course)
    return false unless enrollment
    
    # Check if all previous videos in the section are completed
    previous_videos = @section.videos.where('position < ?', video.position)
    previous_videos.all? do |prev_video|
      enrollment.video_progresses.exists?(video: prev_video, completed: true)
    end
  end

  def check_course_completion(enrollment)
    total_videos = @course.total_videos_count
    completed_videos = enrollment.videos_completed_count
    
    if completed_videos >= total_videos
      enrollment.mark_as_completed!
    end
  rescue => e
    Rails.logger.error "Failed to check course completion: #{e.message}"
  end
end