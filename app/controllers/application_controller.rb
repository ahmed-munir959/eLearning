# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?

  # Flash message types for better UX
  add_flash_types :success, :error, :warning, :info

  def after_sign_in_path_for(resource)
    Rails.logger.info "=== AFTER SIGN IN PATH ==="
    Rails.logger.info "User role: #{resource.role}"
    Rails.logger.info "Is instructor?: #{resource.instructor?}"
    Rails.logger.info "Is student?: #{resource.student?}"
    
    if resource.instructor?
      instructor_dashboard_path
    else
      student_dashboard_path
    end
  end

  protected

  # Authorization helpers
  def ensure_instructor!
    unless current_user&.instructor?
      redirect_to (defined?(root_path) ? root_path : '/'), flash: { error: 'Access denied. Instructor privileges required.' }
      return false
    end
    true
  end

  # UPDATED: Fixed flash syntax
  def ensure_student!
    unless current_user&.student?
      redirect_to root_path, flash: { error: 'Access denied. Student privileges required.' }
      return false
    end
    true
  end

  # ADDED: Missing method that was being called in controllers
  def ensure_course_owner!(course)
    unless current_user&.instructor? && course.instructor == current_user
      redirect_to root_path, flash: { error: 'Access denied. Course owner privileges required.' }
      return false
    end
    true
  end

  # UPDATED: Fixed flash syntax
  def ensure_enrolled_or_owner!(course)
    unless current_user&.can_access_course?(course)
      redirect_to root_path, flash: { error: 'Access denied. You must be enrolled in this course or be the instructor.' }
      return false
    end
    true
  end

  # Helper to find user's enrollment for a course
  def find_enrollment(course)
    return nil unless current_user&.student?
    current_user.enrollments.find_by(course: course)
  end

  private

  def configure_permitted_parameters
    Rails.logger.info "=== CONFIGURING DEVISE PARAMETERS ==="
    Rails.logger.info "Controller: #{params[:controller]}"
    Rails.logger.info "Action: #{params[:action]}"
    
    devise_parameter_sanitizer.permit(:sign_up, keys: [
      :email, :phone_number, :login, :first_name, :last_name, :country, :role,
      :password, :password_confirmation, :bio, :expertise
    ])
    
    devise_parameter_sanitizer.permit(:sign_in, keys: [:login, :email, :phone_number])
    
    devise_parameter_sanitizer.permit(:account_update, keys: [
      :email, :phone_number, :login, :first_name, :last_name, :country, :role,
      :password, :password_confirmation, :current_password, :bio, :expertise, :profile_picture
    ])
    
    Rails.logger.info "Permitted sign_up keys: #{devise_parameter_sanitizer.sanitize(:sign_up).keys}"
  end
end