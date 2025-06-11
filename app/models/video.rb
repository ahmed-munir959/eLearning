# app/models/video.rb
class Video < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :section
  has_many :video_progresses, dependent: :destroy
  has_many :students_who_watched, through: :video_progresses, source: :student
  
  # Active Storage attachment
  has_one_attached :video_file
  
  # ===== VALIDATIONS =====
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, presence: true
  validates :position, presence: true, numericality: { greater_than: 0 }
  validates :section_id, presence: true
  
  # Custom validation for video file or URL
  validate :video_source_present
  validate :video_file_format, if: -> { video_file.attached? }
  
  # Ensure position is unique within section
  validates :position, uniqueness: { scope: :section_id }
  
  # ===== SCOPES =====
  scope :ordered, -> { order(:position) }
  scope :for_section, ->(section) { where(section: section) }
  
  # ===== INSTANCE METHODS =====
  def course
    section.course
  end
  
  def watched_by?(student)
    video_progresses.where(student: student, completed: true).exists?
  end
  
  def progress_for(student)
    video_progresses.find_by(student: student)
  end
  
  def completion_rate
    return 0 if course.enrollment_count.zero?
    
    completed_count = video_progresses.where(completed: true).count
    (completed_count.to_f / course.enrollment_count * 100).round(2)
  end
  
  def next_video
    section.videos.where('position > ?', position).order(:position).first
  end
  
  def previous_video
    section.videos.where('position < ?', position).order(:position).last
  end
  
  # Get video URL - either from attached file or external URL
  def video_url
    if video_file.attached?
      Rails.application.routes.url_helpers.rails_blob_path(video_file, only_path: true)
    elsif video_file_path.present?
      video_file_path
    end
  end
  
  # Check if video is from uploaded file
  def uploaded_video?
    video_file.attached?
  end
  
  # Check if video is from external URL
  def external_video?
    video_file_path.present? && !video_file.attached?
  end
  
  private
  
  def video_source_present
    unless video_file.attached? || video_file_path.present?
      errors.add(:base, "Please upload a video file or provide a video URL")
    end
  end
  
  def video_file_format
    return unless video_file.attached?
    
    acceptable_types = ["video/mp4", "video/mpeg", "video/quicktime", "video/x-msvideo", "video/webm"]
    unless acceptable_types.include?(video_file.content_type)
      errors.add(:video_file, "must be a video file (MP4, MPEG, MOV, AVI, WebM)")
    end
    
    # Optional: Add file size validation (e.g., max 500MB)
    if video_file.byte_size > 500.megabytes
      errors.add(:video_file, "must be less than 500MB")
    end
  end
end