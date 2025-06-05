class RemoveCourseImageFromCourses < ActiveRecord::Migration[8.0]
  def change
    remove_column :courses, :course_image, :string
  end
end
