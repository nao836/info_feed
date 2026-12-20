class ChangeEntriesTimelineIndex < ActiveRecord::Migration[8.1]
  # タイムラインは published_at の降順、同じなら id の降順に並べ、カーソルもこの組で指定する
  def change
    remove_index :entries, :published_at
    add_index :entries, [ :published_at, :id ]
  end
end
