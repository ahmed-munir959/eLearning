class AddDurationToVideos < ActiveRecord::Migration[8.0]
  def change
    add_column :videos, :duration, :integer
  end
end
