#
# db/seeds.rb
#
# This file will:
#   • clear out any existing data,
#   • create two instructors, two courses, sections/videos/quizzes,
#   • create three students, enrollments, video_progress, quiz_attempts,
#   • and print counts at each major step so you see something when you run `rails db:seed`.
#

### 1) Destroy existing data (to make seeds repeatable) ###
VideoProgress.destroy_all
QuizAttempt.destroy_all
Enrollment.destroy_all
Video.destroy_all
Quiz.destroy_all
Section.destroy_all
Course.destroy_all
User.destroy_all

# If you’re on PostgreSQL, reset the primary‐key sequences. (Skip if using SQLite.)
if Rails.env.development?
  ActiveRecord::Base.connection.tables.each do |t|
    ActiveRecord::Base.connection.reset_pk_sequence!(t)
  end
end

puts "✅ Cleared out old data."

### 2) Create Instructors ###
instructor1 = User.create!(
  email: 'instructor@example.com',
  password: 'password',
  first_name: 'John',
  last_name: 'Doe',
  phone_number: '1234567890',
  country: 'USA',
  role: 'instructor',
  bio: 'Experienced teacher',
  expertise: 'Ruby programming',
  confirmed_at: Time.current
)

instructor2 = User.create!(
  email: 'jane.instructor@example.com',
  password: 'password',
  first_name: 'Jane',
  last_name: 'Smith',
  phone_number: '5551234567',
  country: 'Canada',
  role: 'instructor',
  bio: 'Passionate educator',
  expertise: 'JavaScript',
  confirmed_at: Time.current
)

puts "👩‍🏫 Created Instructors: #{User.where(role: 'instructor').count}"

### 3) Create Courses ###
course1 = Course.create!(
  title: 'Intro to Ruby',
  description: 'A beginner-friendly course covering the basics of Ruby programming.',
  status: 'published',
  instructor: instructor1
)

course2 = Course.create!(
  title: 'Advanced JavaScript',
  description: 'In-depth ES6+ features and best practices.',
  status: 'draft',
  instructor: instructor2
)

puts "📚 Created Courses: #{Course.count}"

### 4) Create Sections ###
# — Sections for course1 (“Intro to Ruby”)
section1_1 = Section.create!(
  title: 'Getting Started',
  description: 'Introduction to Ruby and setup instructions.',
  position: 1,
  course: course1
)

section1_2 = Section.create!(
  title: 'Control Structures',
  description: 'Learn about conditionals and loops in Ruby.',
  position: 2,
  course: course1
)

# — Sections for course2 (“Advanced JavaScript”)
section2_1 = Section.create!(
  title: 'ES6 Syntax',
  description: 'Learn let/const, arrow functions, template literals.',
  position: 1,
  course: course2
)

section2_2 = Section.create!(
  title: 'Asynchronous JS',
  description: 'Promises, async/await, and callbacks.',
  position: 2,
  course: course2
)

puts "📖 Created Sections: #{Section.count}"

### 5) Create Videos ###
# — Videos for section1_1 (“Getting Started”)
video1_1 = Video.create!(
  title: 'Installing Ruby',
  description: 'Walkthrough of installing Ruby on your machine.',
  video_file_path: '/videos/install_ruby.mp4',
  position: 1,
  section: section1_1
)

video1_2 = Video.create!(
  title: 'Hello World in Ruby',
  description: 'Your first Ruby script.',
  video_file_path: '/videos/hello_world.mp4',
  position: 2,
  section: section1_1
)

# — Videos for section1_2 (“Control Structures”)
video1_3 = Video.create!(
  title: 'If/Else Statements',
  description: 'Using conditionals to control code flow.',
  video_file_path: '/videos/if_else.mp4',
  position: 1,
  section: section1_2
)

video1_4 = Video.create!(
  title: 'Loops in Ruby',
  description: 'Iterating with while and each.',
  video_file_path: '/videos/loops.mp4',
  position: 2,
  section: section1_2
)

# — Videos for section2_1 (“ES6 Syntax”)
video2_1 = Video.create!(
  title: 'Arrow Functions Deep Dive',
  description: 'Syntax and usage of arrow functions.',
  video_file_path: '/videos/arrow_functions.mp4',
  position: 1,
  section: section2_1
)

video2_2 = Video.create!(
  title: 'Template Literals',
  description: 'Using backticks and embedded expressions.',
  video_file_path: '/videos/template_literals.mp4',
  position: 2,
  section: section2_1
)

puts "🎥 Created Videos: #{Video.count}"

### 6) Create Quizzes ###
# — Quiz for section1_1 (“Getting Started”)
quiz1_1 = Quiz.create!(
  title: 'Setup Verification',
  description: 'Ensure Ruby is installed correctly.',
  problem_statement: 'Write a Ruby script that prints “Ruby is ready!”',
  sample_input: '',
  sample_output: 'Ruby is ready!',
  position_after_video: 2,
  section: section1_1
)

# — Quiz for section1_2 (“Control Structures”)
quiz1_2 = Quiz.create!(
  title: 'Control Structures Quiz',
  description: 'Test your knowledge on if/else and loops.',
  problem_statement: 'Write a loop that prints numbers 1 to 5.',
  sample_input: '',
  sample_output: "1\n2\n3\n4\n5",
  position_after_video: 2,
  section: section1_2
)

# — Quiz for section2_1 (“ES6 Syntax”)
quiz2_1 = Quiz.create!(
  title: 'ES6 Quiz',
  description: 'Test your ES6 knowledge.',
  problem_statement: 'Write a function using arrow syntax that doubles a number.',
  sample_input: '5',
  sample_output: '10',
  position_after_video: 2,
  section: section2_1
)

puts "✏️ Created Quizzes: #{Quiz.count}"

### 7) Create Students ###
student1 = User.create!(
  email: 'student@example.com',
  password: 'password',
  first_name: 'Alice',
  last_name: 'Smith',
  phone_number: '0987654321',
  country: 'USA',
  role: 'student',
  confirmed_at: Time.current
)

student2 = User.create!(
  email: 'bob.student@example.com',
  password: 'password',
  first_name: 'Bob',
  last_name: 'Brown',
  phone_number: '5552223333',
  country: 'USA',
  role: 'student',
  confirmed_at: Time.current
)

temp_student = User.create!(
  email: 'temp.student@example.com',
  password: 'password',
  first_name: 'Temp',
  last_name: 'Student',
  phone_number: '5550001111',
  country: 'Canada',
  role: 'student',
  confirmed_at: Time.current
)

puts "👨‍🎓 Created Students: #{User.where(role: 'student').count}"

### 8) Create Enrollments ###
# — Enroll student1 in course1 (published)
enrollment1 = Enrollment.create!(
  student: student1,
  course: course1,
  status: 'active'
)

# — Attempt to enroll temp_student in course2 (draft) => should fail validation
begin
  Enrollment.create!(student: temp_student, course: course2, status: 'active')
rescue ActiveRecord::RecordInvalid => e
  puts "⚠️  Expected: cannot enroll in draft course: #{e.message}"
end

# — Publish course2, then enroll temp_student
course2.update!(status: 'published')
enrollment2 = Enrollment.create!(
  student: temp_student,
  course: course2,
  status: 'active'
)

# — Enroll student2 in course1
enrollment3 = Enrollment.create!(
  student: student2,
  course: course1,
  status: 'active'
)

puts "📝 Created Enrollments: #{Enrollment.count}"

### 9) Create VideoProgress ###
# — student1 watches video1_1 (completed) and video1_2 (not completed)
VideoProgress.create!(
  student: student1,
  video: video1_1,
  enrollment: enrollment1,
  completed: true
)

VideoProgress.create!(
  student: student1,
  video: video1_2,
  enrollment: enrollment1,
  completed: false
)

# — temp_student watches video2_1 (not completed)
VideoProgress.create!(
  student: temp_student,
  video: video2_1,
  enrollment: enrollment2,
  completed: false
)

# — student2 watches video1_3 (completed)
VideoProgress.create!(
  student: student2,
  video: video1_3,
  enrollment: enrollment3,
  completed: true
)

puts "✅ Created VideoProgress records: #{VideoProgress.count}"

### 10) Create QuizAttempt ###
# — student1 attempts quiz1_1 successfully
QuizAttempt.create!(
  student: student1,
  quiz: quiz1_1,
  enrollment: enrollment1,
  attempted: true,
  submitted_code: 'puts "Ruby is ready!"',
  execution_output: "Ruby is ready!\n",
  execution_error: nil
)

# — student2 attempts quiz1_2 successfully
QuizAttempt.create!(
  student: student2,
  quiz: quiz1_2,
  enrollment: enrollment3,
  attempted: true,
  submitted_code: 'for i in 1..5 do puts i end',
  execution_output: "1\n2\n3\n4\n5\n",
  execution_error: nil
)

# — temp_student attempts quiz2_1 but fails
QuizAttempt.create!(
  student: temp_student,
  quiz: quiz2_1,
  enrollment: enrollment2,
  attempted: true,
  submitted_code: 'double = ->(n) { n * 2 }',
  execution_output: nil,
  execution_error: 'NameError'
)

puts "✍️ Created QuizAttempt records: #{QuizAttempt.count}"

### 11) Mark one enrollment completed ###
enrollment3.mark_as_completed!
puts "🏁 Marked enrollment ##{enrollment3.id} (#{student2.email} in \"#{course1.title}\") as completed."

### 12) Final Summary ###
puts "===== FINAL COUNTS ====="
puts "Users (total): #{User.count}    (Instructors: #{User.where(role: 'instructor').count}, Students: #{User.where(role: 'student').count})"
puts "Courses: #{Course.count}"
puts "Sections: #{Section.count}"
puts "Videos: #{Video.count}"
puts "Quizzes: #{Quiz.count}"
puts "Enrollments: #{Enrollment.count}"
puts "VideoProgresses: #{VideoProgress.count}"
puts "QuizAttempts: #{QuizAttempt.count}"
puts "Seeding finished. 🎉"
