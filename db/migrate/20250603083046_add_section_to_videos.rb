class AddSectionToVideos < ActiveRecord::Migration[8.0]
  def change
    add_reference :videos, :section, null: false, foreign_key: true
  end
end
