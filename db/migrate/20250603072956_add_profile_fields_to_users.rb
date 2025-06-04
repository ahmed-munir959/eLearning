class AddProfileFieldsToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :profile_picture, :string
    add_column :users, :bio, :text
    add_column :users, :expertise, :text
  end
end
