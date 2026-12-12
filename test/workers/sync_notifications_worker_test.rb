# frozen_string_literal: true

require 'test_helper'

class SyncNotificationsWorkerTest < ActiveSupport::TestCase
  setup do
    stub_repository_request
    @user = create(:user)
    @stubbed_user_notification_sync = stub_notifications_request.with(headers: {
      'Authorization' => "token #{@user.access_token}"
    })
  end

  test 'syncs a given users notifications' do
    User.stubs(:find_by).with(id: @user.id).returns(@user)
    @user.expects(:sync_notifications_in_foreground).once

    SyncNotificationsWorker.new.perform(@user.id)
  end

  test 'logs a successful sync on a single line' do
    output = capture_rails_log { SyncNotificationsWorker.new.perform(@user.id) }

    assert_requested @stubbed_user_notification_sync, at_least_times: 1
    assert_equal ["#{@user.github_login} synced their notifications"], output.lines(chomp: true)
  end

  test 'logs the archive and a single sync reopening for a merged PR without a new comment' do
    stub_fetch_subject_enabled(value: false)
    thread = JSON.parse(file_fixture('morty_notifications.json').read).find { |n| n['subject']['type'] == 'PullRequest' }
    stub_notifications_request(body: [thread].to_json)
    worker = SyncNotificationsWorker.new
    worker.perform(@user.id)
    notification = @user.notifications.find_by!(github_id: thread['id'])
    create(:subject, url: notification.subject_url, state: 'merged')
    previous = notification.updated_at.utc.iso8601

    freeze_time do
      output = capture_rails_log do
        undo = NotificationUndoAction.record_archive!(@user, @user.notifications)
        Notification.archive(@user.notifications, true, undo_action: undo)
        worker.perform(@user.id)
        assert notification.reload.archived?
        thread['updated_at'] = (notification.updated_at + 1.minute).utc.iso8601
        stub_notifications_request(body: [thread].to_json)
        worker.perform(@user.id)
      end

      refute notification.reload.archived?
      assert_includes output, "notification_archive user_id=#{@user.id} archived_at=#{Time.current.utc.iso8601(6)} github_ids=#{notification.github_id}"
      events = output.lines.grep(/notification_sync_unarchive/)
      assert_equal 1, events.size
      assert_includes events.first, "user_id=#{@user.id} github_id=#{notification.github_id}"
      assert_includes events.first, "previous_updated_at=#{previous} incoming_updated_at=#{thread['updated_at']}"
      assert_includes events.first, 'subject_type=PullRequest state=merged latest_comment_changed=false'
    end
  end

  test 'logs an unauthorized sync on a single line' do
    DownloadService.any_instance.stubs(:download).raises(Octokit::Unauthorized)

    output = capture_rails_log { SyncNotificationsWorker.new.perform(@user.id) }

    assert_equal 1, output.lines.size
    assert_match(/\A#{@user.github_login} failed to sync notifications -- /, output)
  end

  def capture_rails_log
    io = StringIO.new
    original = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(io, level: :info, formatter: ->(_severity, _time, _progname, msg) { "#{msg}\n" })
    yield
    io.string
  ensure
    Rails.logger = original
  end

  test 'locks duplicate user notification syncs until execution' do
    assert_equal :until_executed, SyncNotificationsWorker.get_sidekiq_options['lock']
  end

  test 'gracefully handles failed sync and stores exception' do
    User.any_instance.stubs(:sync_notifications_in_foreground).raises(Octokit::BadGateway)

    Sidekiq.testing!(:inline) do
      job_id = SyncNotificationsWorker.perform_async(@user.id)
      assert_equal 'Octokit::BadGateway', Sidekiq::Status::get(job_id, :exception)
    end

    refute_requested(@stubbed_user_notification_sync)
  end

  test 'gracefully handles failed user notification syncs' do
    User.any_instance.stubs(:sync_notifications_in_foreground).raises(Octokit::BadGateway)

    assert_nothing_raised do
      Sidekiq.testing!(:inline) do
        SyncNotificationsWorker.perform_async(@user.id)
      end
    end

    refute_requested(@stubbed_user_notification_sync)
  end

  test 'gracefully handles failed user notification syncs with wrong token' do
    User.any_instance.stubs(:sync_notifications_in_foreground).raises(Octokit::Unauthorized)

    assert_nothing_raised do
      Sidekiq.testing!(:inline) do
        SyncNotificationsWorker.perform_async(@user.id)
      end
    end

    refute_requested(@stubbed_user_notification_sync)
  end

  test 'gracefully handles forbidden user notification syncs' do
    User.any_instance.stubs(:sync_notifications_in_foreground).raises(Octokit::Forbidden)

    assert_nothing_raised do
      Sidekiq.testing!(:inline) do
        SyncNotificationsWorker.perform_async(@user.id)
      end
    end

    refute_requested(@stubbed_user_notification_sync)
  end

  test 'gracefully handles failed user notification syncs when user is offline' do
    User.any_instance.stubs(:sync_notifications_in_foreground).raises(Faraday::ConnectionFailed.new('offline error'))

    assert_nothing_raised do
      Sidekiq.testing!(:inline) do
        SyncNotificationsWorker.perform_async(@user.id)
      end
    end

    refute_requested(@stubbed_user_notification_sync)
  end
end
