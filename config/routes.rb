# config/routes.rb
Rails.application.routes.draw do
  # Devise routes for authentication
  devise_for :users

  # Root route
  root 'home#index'

  # Home controller routes
  get 'about',           to: 'home#about'
  get 'contact',         to: 'home#contact'
  get 'dashboard',       to: 'home#dashboard'     # Generic dashboard redirect
  get 'search',          to: 'home#search'
  get 'notifications',   to: 'home#notifications'
  get 'profile',         to: 'home#profile'
  get 'settings',        to: 'home#settings'
  patch 'profile',       to: 'home#update_profile'

  # Dashboard & Analytics routes (enhanced)
  get 'instructor/dashboard',   to: 'instructor#dashboard'
  get 'student/dashboard',      to: 'student#dashboard'
  get 'instructor/analytics',   to: 'instructor#analytics'
  get 'student/progress',       to: 'student#progress'

  # Main courses routes
  resources :courses do
    member do
      post  :enroll        # POST   /courses/:id/enroll
      patch :publish       # PATCH  /courses/:id/publish
      patch :unpublish     # PATCH  /courses/:id/unpublish
    end

    # Nested sections routes
    resources :sections do
      member do
        patch :move_up      # PATCH /courses/:course_id/sections/:id/move_up
        patch :move_down    # PATCH /courses/:course_id/sections/:id/move_down
      end

      # Nested videos routes
      resources :videos do
        member do
          patch :move_up
          patch :move_down
          post  :mark_complete  # For students to mark video as completed
        end
      end

      # Nested quizzes routes
      resources :quizzes do
        member do
          post :attempt       # POST /courses/:course_id/sections/:section_id/quizzes/:id/attempt
          get  :results       # GET  /courses/:course_id/sections/:section_id/quizzes/:id/results
        end

        # Nested quiz_attempts routes (all except :edit)
        resources :quiz_attempts, except: [:index, :new]
      end
    end

    # Direct course-level enrollments routes
    resources :enrollments, only: [:index, :show, :destroy] do
      member do
        patch :mark_complete
        get   :certificate    # GET /courses/:course_id/enrollments/:id/certificate
      end
    end
  end

  # Student-specific enrollment routes (for student dashboard)
  resources :enrollments, only: [:index, :show], path: 'my-enrollments'

  # Instructor namespace (dashboard & analytics)
  namespace :instructor do
    resources :courses, only: [:index] do
      resources :analytics, only: [:index, :show]
    end
  end

  # Student namespace (dashboard & progress)
  namespace :student do
    resources :courses, only: [:index] do
      member do
        get :progress
      end
    end
    resources :enrollments, only: [:index, :show]
  end

  # API routes (for future AJAX functionality)
  namespace :api do
    namespace :v1 do
      resources :courses, only: [:index, :show] do
        resources :sections, only: [:index, :show] do
          resources :videos, only: [:show] do
            member do
              post :update_progress
            end
          end
          resources :quizzes, only: [:show] do
            member do
              post :submit_attempt
            end
          end
        end
      end
    end
  end

  # Health check route
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA service-worker & manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest"       => "rails/pwa#manifest",        as: :pwa_manifest
end