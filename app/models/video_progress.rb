# app/models/video_progress.rb
class VideoProgress < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :student, class_name: 'User'
  belongs_to :video
  belongs_to :enrollment
  
  # ===== VALIDATIONS =====
  validates :student_id, presence: true
  validates :video_id, presence: true
  validates :enrollment_id, presence: true
  
  # Prevent duplicate progress records
  validates :student_id, uniqueness: { scope: [:video_id, :enrollment_id] }
  
  # Custom validations
  validate :student_must_be_enrolled_in_course
  validate :video_must_belong_to_enrolled_course
  
  # ===== CALLBACKS =====
  before_save :set_completed_at
  
  # ===== SCOPES =====
  scope :completed, -> { where(completed: true) }
  scope :for_student, ->(student) { where(student: student) }
  scope :for_video, ->(video) { where(video: video) }
  scope :for_enrollment, ->(enrollment) { where(enrollment: enrollment) }
  
  # ===== INSTANCE METHODS =====
  def mark_as_completed!
    update!(completed: true, completed_at: Time.current)
  end
  
  def course
    enrollment.course
  end


  # Override to look up enrollment if enrollment_id wasn’t provided
  def enrollment
    # If enrollment_id is present, use it directly
    return super if enrollment_id.present?
  
  # Otherwise, find enrollment based on student and video's course
    student.enrollments.find_by(course: video.course) if student.present? && video.present?
  end



  private
  
  def student_must_be_enrolled_in_course
    if enrollment.present? && student.present? && enrollment.student_id != student_id
      errors.add(:base, "Student must match enrollment")
    end
  end
  
  def video_must_belong_to_enrolled_course
    if video.present? && enrollment.present? && video.course != enrollment.course
      errors.add(:base, "Video must belong to enrolled course")
    end
  end
  
  def set_completed_at
    if completed_changed? && completed?
      self.completed_at = Time.current
    elsif completed_changed? && !completed?
      self.completed_at = nil
    end
  end
end