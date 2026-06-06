class Message < ApplicationRecord
  acts_as_message
  has_many_attached :attachments

  after_create_commit { broadcast_append_to "chat_#{chat_id}", target: "messages" }
  after_update_commit { broadcast_replace_to "chat_#{chat_id}" }

  def broadcast_append_chunk(content)
    broadcast_append_to "chat_#{chat_id}",
      target: "message_#{id}_content",
      content: ERB::Util.html_escape(content.to_s)
  end
end
