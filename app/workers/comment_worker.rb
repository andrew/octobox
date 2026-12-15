class CommentWorker
  include Sidekiq::Worker
  sidekiq_options queue: :comments, lock: :until_and_while_executing, retry: 5

  sidekiq_retries_exhausted do |job|
    Comment.where(id: job['args'].first, github_id: nil).destroy_all
  end

  def perform(comment_id, user_id, subject_id)
    comment = Comment.find_by_id(comment_id)
    user = User.find_by_id(user_id)
    subject = Subject.find_by_id(subject_id)
    if comment && user && subject && subject.commentable?
      begin
        subject.comment_on_github(comment, user)
      rescue Octokit::NotFound, Octokit::Unauthorized, Octokit::Forbidden
        comment.try(:destroy)
      rescue Faraday::TimeoutError => exception
        # GitHub may have stored the reply, so a retry could post it twice.
        logger.error("[ERROR] CommentWorkerJob#perform #{user.github_login} - #{exception.class}: #{exception.message}")
      end
    else
      comment.try(:destroy)
    end
  end
end
