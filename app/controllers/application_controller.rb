# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  before_action :configure_permitted_parameters, if: :devise_controller?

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

  private

  def configure_permitted_parameters
    Rails.logger.info "=== CONFIGURING DEVISE PARAMETERS ==="
    Rails.logger.info "Controller: #{params[:controller]}"
    Rails.logger.info "Action: #{params[:action]}"
    
    # Fix the parameter sanitization
    devise_parameter_sanitizer.permit(:sign_up, keys: [
      :email, :phone_number, :login, :first_name, :last_name, :country, :role,
      :password, :password_confirmation
    ])
    
    devise_parameter_sanitizer.permit(:sign_in, keys: [:login, :email, :phone_number])
    
    devise_parameter_sanitizer.permit(:account_update, keys: [
      :email, :phone_number, :login, :first_name, :last_name, :country, :role,
      :password, :password_confirmation, :current_password
    ])
    
    Rails.logger.info "Permitted sign_up keys: #{devise_parameter_sanitizer.sanitize(:sign_up).keys}"
  end
end