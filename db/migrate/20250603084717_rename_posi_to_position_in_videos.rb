class RenamePosiToPositionInVideos < ActiveRecord::Migration[8.0]
  def change
    rename_column :videos, :posi, :position

    # Tell Postgres exactly how to turn the old values into integers
    change_column :videos, :position, 'integer USING position::integer'
  end
end
