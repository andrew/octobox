# frozen_string_literal: true

require 'application_system_test_case'

class LiveCommentsTest < ApplicationSystemTestCase
  setup do
    Octobox.config.stubs(:push_notifications).returns(true)
    @issue = create(:subject)
    user = create(:user)
    @notification = create(:notification, user: user, subject: @issue)
    sign_in_as(user)
  end

  test 'opening a thread directly shows new comments and edits without a reload' do
    visit notification_path(@notification, q: 'state:open')
    assert_live_comments
  end

  test 'the expanded comments page shows new comments and edits without a reload' do
    visit expand_comments_notification_path(@notification)
    assert_live_comments
  end

  def assert_live_comments
    assert_selector '.discussion-thread' do
      page.evaluate_script('!!App.comments && App.comments.subscribed === true')
    end
    comment = create(:comment, subject: @issue, body: 'First draft')
    assert_selector "#comment-#{comment.id}", text: 'First draft'
    comment.update!(body: 'Edited draft')
    assert_selector "#comment-#{comment.id}", text: 'Edited draft', count: 1
  end
end
