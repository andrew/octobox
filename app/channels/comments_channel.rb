class CommentsChannel < ApplicationCable::Channel

  def subscribed
    if current_user.nil?
        reject
    else
      subject = current_user.notifications.find(params[:notification]).subject
      return reject if subject.nil?
      stream_from "comments:#{subject.id}"
    end
  end

  def unsubscribed
    stop_all_streams
  end
end
