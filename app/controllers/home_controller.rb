# app/controllers/home_controller.rb
class HomeController < ApplicationController
  # Allow non-authenticated users to view landing page
  skip_before_action :authenticate_user!, only: [:index, :about, :contact]
  
  before_action :redirect_authenticated_users, only: [:index]

  def index
    if user_signed_in?
      # Redirect authenticated users to their appropriate dashboard
      redirect_to_dashboard
    else
      # Show landing page for non-authenticated users
      @featured_courses = Course.published
                               .includes(:instructor, :sections)
                               .limit(6)
                               .order(created_at: :desc)
      
      @stats = {
        total_courses: Course.published.count,
        total_instructors: User.instructor.count,
        total_students: User.student.count,
        total_enrollments: Enrollment.active.count
      }
    end
  end

  def about
    # Static about page - can be accessed by anyone
    @page_title = "About Us"
    @content_type = "about"
    render :index
  end

  def contact
    # Static contact page - can be accessed by anyone
    @page_title = "Contact Us"
    @content_type = "contact"
    render :index
  end

  def dashboard
    # Generic dashboard that redirects to appropriate user dashboard
    ensure_authenticated_user!
    redirect_to_dashboard
  end

  def search
    ensure_authenticated_user!
    
    @page_title = "Search Results"
    @content_type = "search"
    @query = params[:q]&.strip
    @results = []
    
    if @query.present?
      if current_user.instructor?
        # Instructors search their own courses
        @results = current_user.courses
                              .where("title ILIKE ? OR description ILIKE ?", 
                                    "%#{@query}%", "%#{@query}%")
                              .includes(:sections, :enrollments)
      else
        # Students search published courses
        @results = Course.published
                         .where("title ILIKE ? OR description ILIKE ?", 
                               "%#{@query}%", "%#{@query}%")
                         .includes(:instructor, :sections)
      end
    end
    
    @results = @results.limit(12) if @results.respond_to?(:limit)
    
    respond_to do |format|
      format.html { render :index }
      format.json { render json: { courses: @results, query: @query } }
    end
  end

  def notifications
    ensure_authenticated_user!
    
    @page_title = "Notifications"
    @content_type = "notifications"
    @notifications = []
    
    if current_user.instructor?
      # Instructor notifications
      @notifications += get_instructor_notifications
    else
      # Student notifications
      @notifications += get_student_notifications
    end
    
    @notifications = @notifications.sort_by { |n| n[:created_at] }.reverse
    render :index
  end

  def profile
    ensure_authenticated_user!
    @page_title = "Profile"
    @content_type = "profile"
    @user = current_user
    render :index
  end

  def settings
    ensure_authenticated_user!
    @page_title = "Settings"
    @content_type = "settings"
    @user = current_user
    render :index
  end

  def update_profile
    ensure_authenticated_user!
    
    if current_user.update(profile_params)
      redirect_to profile_path, notice: 'Profile updated successfully!'
    else
      @page_title = "Profile"
      @content_type = "profile"
      @user = current_user
      render :index, status: :unprocessable_entity
    end
  end

  private

  def redirect_authenticated_users
    redirect_to_dashboard if user_signed_in?
  end

  def redirect_to_dashboard
    if current_user.instructor?
      redirect_to instructor_dashboard_path
    elsif current_user.student?
      redirect_to student_dashboard_path
    else
      # Fallback for users without proper roles
      redirect_to root_path, alert: 'Please contact support to set up your account properly.'
    end
  end

  def ensure_authenticated_user!
    unless user_signed_in?
      redirect_to new_user_session_path, alert: 'Please sign in to access this page.'
    end
  end

  def get_instructor_notifications
    notifications = []
    
    # New enrollments in instructor's courses
    recent_enrollments = Enrollment.joins(:course)
                                  .where(courses: { instructor: current_user })
                                  .where('enrollments.created_at > ?', 7.days.ago)
                                  .includes(:student, :course)
    
    recent_enrollments.each do |enrollment|
      notifications << {
        type: 'enrollment',
        title: 'New Student Enrollment',
        message: "#{enrollment.student.full_name} enrolled in #{enrollment.course.title}",
        created_at: enrollment.created_at,
        url: course_enrollments_path(enrollment.course)
      }
    end
    
    # Recent quiz attempts on instructor's courses (with safety check)
    if defined?(QuizAttempt)
      recent_attempts = QuizAttempt.joins(quiz: { section: :course })
                                   .where(courses: { instructor: current_user })
                                   .where(attempted: true)
                                   .where('quiz_attempts.created_at > ?', 3.days.ago)
                                   .includes(:student, quiz: { section: :course })
                                   .limit(10)
      
      recent_attempts.each do |attempt|
        notifications << {
          type: 'quiz_attempt',
          title: 'New Quiz Submission',
          message: "#{attempt.student.full_name} submitted #{attempt.quiz.title}",
          created_at: attempt.created_at,
          url: course_section_quiz_path(attempt.quiz.section.course, attempt.quiz.section, attempt.quiz)
        }
      end
    end
    
    notifications
  end

  def get_student_notifications
    notifications = []
    
    # Course completion notifications
    completed_enrollments = current_user.enrollments
                                       .completed
                                       .where('completed_at > ?', 7.days.ago)
                                       .includes(:course)
    
    completed_enrollments.each do |enrollment|
      notifications << {
        type: 'course_completion',
        title: 'Course Completed!',
        message: "Congratulations! You completed #{enrollment.course.title}",
        created_at: enrollment.completed_at,
        url: course_path(enrollment.course)
      }
    end
    
    # New courses in enrolled categories (future feature)
    # For now, just show recently published courses
    recent_courses = Course.published
                          .where('created_at > ?', 7.days.ago)
                          .includes(:instructor)
                          .limit(5)
    
    recent_courses.each do |course|
      notifications << {
        type: 'new_course',
        title: 'New Course Available',
        message: "#{course.instructor.full_name} published #{course.title}",
        created_at: course.created_at,
        url: course_path(course)
      }
    end
    
    notifications
  end

  def profile_params
    allowed_params = [:first_name, :last_name, :phone_number, :country, :profile_picture]
    
    # Add role-specific parameters
    if current_user.instructor?
      allowed_params += [:bio, :expertise]
    end
    
    params.require(:user).permit(allowed_params)
  end
end