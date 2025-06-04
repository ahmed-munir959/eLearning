require "test_helper"

class EnrollmentsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get enrollments_index_url
    assert_response :success
  end

  test "should get show" do
    get enrollments_show_url
    assert_response :success
  end

  test "should get destroy" do
    get enrollments_destroy_url
    assert_response :success
  end

  test "should get mark_complete" do
    get enrollments_mark_complete_url
    assert_response :success
  end

  test "should get certificate" do
    get enrollments_certificate_url
    assert_response :success
  end
end
