class AddUserToChats < ActiveRecord::Migration[7.2]
  def change
    add_reference :chats, :user, null: false, foreign_key: true
  end
end
